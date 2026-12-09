import nodemailer from 'nodemailer';
import type { AppEnv } from '../config/env.js';
import type { OtpChannel, OtpPurpose } from '../types/models.js';

export interface OtpDispatchResult {
  deliveredVia: 'smtp' | 'twilio' | 'dev_log';
  devCode?: string;
}

export type ImportantEmailEvent =
  | 'welcome'
  | 'login_alert'
  | 'password_changed'
  | 'account_deleted';

export interface ImportantEmailInput {
  to: string;
  displayName?: string | null;
  event: ImportantEmailEvent;
  detail?: string;
}

function escapeHtml(raw: string): string {
  return raw
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

function renderBrandedEmail(params: {
  title: string;
  greeting: string;
  bodyLines: string[];
  highlightCode?: string;
  footerNote: string;
}): { html: string; text: string } {
  const { title, greeting, bodyLines, highlightCode, footerNote } = params;
  const escapedBody = bodyLines
    .map((line) => `<p style="margin:0 0 12px;color:#334155;font-size:15px;line-height:1.55;">${escapeHtml(line)}</p>`)
    .join('');

  const codeBlock = highlightCode
    ? `<div style="margin:20px 0;padding:16px;background:#F1F5F9;border-radius:10px;text-align:center;">
         <span style="font-family:monospace;font-size:28px;font-weight:700;letter-spacing:6px;color:#0F172A;">${escapeHtml(highlightCode)}</span>
       </div>`
    : '';

  const html = `<!DOCTYPE html>
<html>
  <body style="margin:0;padding:24px;background:#F8FAFC;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,sans-serif;">
    <div style="max-width:520px;margin:0 auto;background:#FFFFFF;border:1px solid #E2E8F0;border-radius:14px;padding:28px;">
      <div style="margin-bottom:18px;font-size:20px;font-weight:700;color:#0F766E;">FinTrack <span style="font-weight:400;color:#64748B;font-size:13px;">by Elvyntra</span></div>
      <h2 style="margin:0 0 12px;font-size:19px;color:#0F172A;">${escapeHtml(title)}</h2>
      <p style="margin:0 0 12px;color:#334155;font-size:15px;">${escapeHtml(greeting)}</p>
      ${escapedBody}
      ${codeBlock}
      <hr style="border:none;border-top:1px solid #E2E8F0;margin:22px 0 14px;" />
      <p style="margin:0;color:#64748B;font-size:12px;line-height:1.5;">${escapeHtml(footerNote)}</p>
    </div>
  </body>
</html>`;

  const text = [
    `FinTrack by Elvyntra — ${title}`,
    '',
    greeting,
    ...bodyLines,
    ...(highlightCode ? ['', `Code: ${highlightCode}`] : []),
    '',
    footerNote,
  ].join('\n');

  return { html, text };
}

export class OtpDeliveryService {
  private readonly env: AppEnv;
  private readonly transporter: nodemailer.Transporter | null;

  constructor(env: AppEnv) {
    this.env = env;
    this.transporter = env.SMTP_HOST
      ? nodemailer.createTransport({
          host: env.SMTP_HOST,
          port: env.SMTP_PORT,
          secure: env.SMTP_SECURE || env.SMTP_PORT === 465,
          auth: env.SMTP_USER
            ? {
                user: env.SMTP_USER,
                pass: env.SMTP_PASS,
              }
            : undefined,
        })
      : null;
  }

  get isSmtpConfigured(): boolean {
    return this.transporter !== null;
  }

  /** Verifies SMTP connectivity and credentials at startup when configured. */
  async verifySmtp(): Promise<boolean> {
    if (!this.transporter) return false;
    await this.transporter.verify();
    return true;
  }

  async sendOtp(
    channel: OtpChannel,
    target: string,
    purpose: OtpPurpose,
    code: string,
  ): Promise<OtpDispatchResult> {
    const purposeLabel = {
      signup: 'Account Verification',
      login: 'Sign-In Verification',
      reset_password: 'Password Reset',
      verify_contact: 'Contact Verification',
    }[purpose];

    if (channel === 'email' && this.transporter) {
      const { html, text } = renderBrandedEmail({
        title: `${purposeLabel} Code`,
        greeting: 'Hello,',
        bodyLines: [
          `Use the 6-digit verification code below to complete your ${purposeLabel.toLowerCase()} in FinTrack:`,
          'This code expires in 10 minutes.',
        ],
        highlightCode: code,
        footerNote: 'If you did not request this code, you can safely ignore this email.',
      });

      await this.transporter.sendMail({
        from: this.env.SMTP_FROM,
        to: target,
        subject: `FinTrack ${purposeLabel} Code: ${code}`,
        text,
        html,
      });
      return { deliveredVia: 'smtp' };
    }

    if (
      channel === 'phone' &&
      this.env.TWILIO_ACCOUNT_SID &&
      this.env.TWILIO_AUTH_TOKEN &&
      this.env.TWILIO_FROM_NUMBER
    ) {
      const url = `https://api.twilio.com/2010-04-01/Accounts/${this.env.TWILIO_ACCOUNT_SID}/Messages.json`;
      const auth = Buffer.from(
        `${this.env.TWILIO_ACCOUNT_SID}:${this.env.TWILIO_AUTH_TOKEN}`,
      ).toString('base64');
      const body = new URLSearchParams({
        To: target,
        From: this.env.TWILIO_FROM_NUMBER,
        Body: `FinTrack ${purposeLabel} code: ${code}. Valid for 10 minutes.`,
      });
      const res = await fetch(url, {
        method: 'POST',
        headers: {
          Authorization: `Basic ${auth}`,
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body,
      });
      if (!res.ok) {
        const text = await res.text();
        throw new Error(`SMS delivery failed (${res.status}): ${text}`);
      }
      return { deliveredVia: 'twilio' };
    }

    if (this.env.NODE_ENV === 'production') {
      throw new Error(
        `No ${channel} delivery provider configured (configure ${
          channel === 'email' ? 'SMTP_HOST' : 'TWILIO_*'
        } in production).`,
      );
    }

    // Non-production fallback for local testing without external SMTP/SMS credentials
    if (this.env.NODE_ENV !== 'test') {
      console.info(`[DEV OTP] channel=${channel} purpose=${purpose} code=${code}`);
    }
    return {
      deliveredVia: 'dev_log',
      devCode: this.env.ALLOW_DEV_OTP_ECHO ? code : undefined,
    };
  }

  /** Sends important security & account lifecycle emails via SMTP when configured. */
  async sendImportantEmail(input: ImportantEmailInput): Promise<'smtp' | 'dev_log'> {
    const name = input.displayName?.trim() || 'FinTrack User';
    const timestamp = new Date().toUTCString();

    const template = {
      welcome: {
        subject: 'Welcome to FinTrack by Elvyntra',
        title: 'Your FinTrack ID Is Ready',
        bodyLines: [
          'Your FinTrack account has been created and is ready to back up and restore your wallets, budgets, goals, and transactions across devices.',
          ...(input.detail ? [input.detail] : []),
        ],
        footerNote: 'Thank you for choosing FinTrack by Elvyntra.',
      },
      login_alert: {
        subject: 'New Sign-In to Your FinTrack Account',
        title: 'Security Notice: New Sign-In',
        bodyLines: [
          `A new sign-in to your FinTrack account occurred on ${timestamp}.`,
          ...(input.detail ? [input.detail] : []),
        ],
        footerNote:
          'If this was not you, reset your password immediately from the FinTrack login screen.',
      },
      password_changed: {
        subject: 'Your FinTrack Password Was Updated',
        title: 'Password Changed Successfully',
        bodyLines: [
          `Your FinTrack account password was changed on ${timestamp}.`,
          'All previous active sessions have been signed out for your protection.',
        ],
        footerNote:
          'If you did not authorize this change, reset your password immediately.',
      },
      account_deleted: {
        subject: 'Your FinTrack Cloud Account Has Been Deleted',
        title: 'Account & Cloud Data Erased',
        bodyLines: [
          `Your FinTrack cloud account, synced records, and stored receipts were permanently deleted on ${timestamp}.`,
          'Any data kept locally on your device remains under your control.',
        ],
        footerNote: 'This confirmation was sent to notify you of permanent account deletion.',
      },
    }[input.event];

    if (this.transporter) {
      const { html, text } = renderBrandedEmail({
        title: template.title,
        greeting: `Hi ${name},`,
        bodyLines: template.bodyLines,
        footerNote: template.footerNote,
      });
      await this.transporter.sendMail({
        from: this.env.SMTP_FROM,
        to: input.to,
        subject: template.subject,
        text,
        html,
      });
      return 'smtp';
    }

    if (this.env.NODE_ENV !== 'test') {
      console.info(`[DEV EMAIL] event=${input.event}`);
    }
    return 'dev_log';
  }
}
