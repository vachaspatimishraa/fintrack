import { OAuth2Client } from 'google-auth-library';

export interface VerifiedGoogleIdentity {
  sub: string;
  email: string | null;
  emailVerified: boolean;
  name: string | null;
  picture: string | null;
}

export interface GoogleTokenVerifier {
  verifyIdToken(idToken: string): Promise<VerifiedGoogleIdentity>;
}

export class OAuthGoogleTokenVerifier implements GoogleTokenVerifier {
  private readonly client: OAuth2Client;
  private readonly clientId: string;

  constructor(googleWebClientId: string) {
    this.clientId = googleWebClientId;
    this.client = new OAuth2Client(googleWebClientId);
  }

  async verifyIdToken(idToken: string): Promise<VerifiedGoogleIdentity> {
    if (!this.clientId) {
      throw new Error('GOOGLE_WEB_CLIENT_ID is not configured on the backend.');
    }
    const ticket = await this.client.verifyIdToken({
      idToken,
      audience: this.clientId,
    });
    const payload = ticket.getPayload();
    if (!payload || !payload.sub) {
      throw new Error('Invalid Google ID token payload.');
    }
    return {
      sub: payload.sub,
      email: payload.email ? payload.email.toLowerCase() : null,
      emailVerified: Boolean(payload.email_verified),
      name: payload.name ?? null,
      picture: payload.picture ?? null,
    };
  }
}
