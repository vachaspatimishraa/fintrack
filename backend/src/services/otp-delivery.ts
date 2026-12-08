import nodemailer from 'nodemailer';
import type { AppEnv } from '../config/env.js';
import type { OtpChannel, OtpPurpose } from '../types/models.js';

export interface OtpDispatchResult {
  deliveredVia: 'smtp' | 'twilio' | 'dev_log';
  devCode?: string;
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
          secure: env.SMTP_SECURE,
          auth: env.SMTP_USER
            ? {
                user: env.SMTP_USER,
                pass: env.SMTP_PASS,
              }
            : undefined,
        })
      : null;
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
      await this.transporter.sendMail({
        from: this.env.SMTP_FROM,
        to: target,
        subject: `FinTrack ${purposeLabel} Code: ${code}`,
        text: `Your FinTrack verification code is ${code}. It expires in 10 minutes. If you did not request this code, ignore this message.`,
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
}
