import type { Bindings } from '../types/env';

export interface EmailRecipient {
  email: string;
  name?: string;
}

export interface EmailMessage {
  to: EmailRecipient;
  subject: string;
  html: string;
  text: string;
  replyTo?: EmailRecipient;
  tags?: string[];
}

export interface EmailSendResult {
  provider: 'brevo' | 'console';
  messageId?: string;
}

export interface EmailProvider {
  send(message: EmailMessage): Promise<EmailSendResult>;
}

export class EmailDeliveryError extends Error {
  constructor(
    message: string,
    public readonly statusCode?: number,
  ) {
    super(message);
    this.name = 'EmailDeliveryError';
  }
}

class ConsoleEmailProvider implements EmailProvider {
  async send(message: EmailMessage): Promise<EmailSendResult> {
    console.log(
      [
        '================ [EMAIL CONSOLE PREVIEW] ================',
        `To: ${message.to.name ? `${message.to.name} <${message.to.email}>` : message.to.email}`,
        `Subject: ${message.subject}`,
        '---------------------------------------------------------',
        message.text,
        '=========================================================',
      ].join('\n'),
    );
    return {
      provider: 'console',
      messageId: `console-${crypto.randomUUID()}`,
    };
  }
}

class BrevoEmailProvider implements EmailProvider {
  constructor(
    private readonly apiKey: string,
    private readonly fromEmail: string,
    private readonly fromName: string,
  ) {}

  async send(message: EmailMessage): Promise<EmailSendResult> {
    const payload: Record<string, unknown> = {
      sender: {
        email: this.fromEmail,
        name: this.fromName,
      },
      to: [
        {
          email: message.to.email,
          ...(message.to.name ? { name: message.to.name } : {}),
        },
      ],
      subject: message.subject,
      htmlContent: message.html,
      textContent: message.text,
    };

    if (message.replyTo) {
      payload.replyTo = {
        email: message.replyTo.email,
        ...(message.replyTo.name ? { name: message.replyTo.name } : {}),
      };
    }

    if (message.tags && message.tags.length > 0) {
      payload.tags = message.tags;
    }

    let response: Response;
    try {
      response = await fetch('https://api.brevo.com/v3/smtp/email', {
        method: 'POST',
        headers: {
          accept: 'application/json',
          'content-type': 'application/json',
          'api-key': this.apiKey,
        },
        body: JSON.stringify(payload),
      });
    } catch (error) {
      const detail = error instanceof Error ? error.message : 'Network error';
      throw new EmailDeliveryError(
        `No pudimos conectar con el servicio de correo: ${detail}`,
      );
    }

    if (!response.ok) {
      const bodyText = await response.text().catch(() => '');
      console.error('Brevo API error:', response.status, bodyText);
      throw new EmailDeliveryError(
        'No fue posible enviar el correo en este momento. Intenta de nuevo en unos segundos.',
        response.status,
      );
    }

    const data = (await response.json().catch(() => ({}))) as {
      messageId?: string;
    };

    return {
      provider: 'brevo',
      messageId: data.messageId,
    };
  }
}

export function getAppPublicUrl(env: Bindings): string {
  const configured = env.APP_PUBLIC_URL?.trim();
  if (configured && configured.length > 0) {
    return configured.replace(/\/+$/, '');
  }
  return 'https://puenteestelar.pages.dev';
}

export function isConsoleEmailMode(env: Bindings): boolean {
  if (env.EMAIL_PROVIDER === 'console') return true;
  return !env.BREVO_API_KEY?.trim();
}

export function createEmailService(env: Bindings): EmailProvider {
  const forcedProvider = env.EMAIL_PROVIDER?.trim().toLowerCase();
  const apiKey = env.BREVO_API_KEY?.trim();
  const fromEmail = env.EMAIL_FROM_ADDRESS?.trim();
  const fromName = env.EMAIL_FROM_NAME?.trim() || 'Puente Estelar';

  if (forcedProvider === 'console' || !apiKey) {
    return new ConsoleEmailProvider();
  }

  if (!fromEmail) {
    throw new EmailDeliveryError(
      'Falta configurar EMAIL_FROM_ADDRESS con el correo remitente verificado en Brevo.',
    );
  }

  if (apiKey.startsWith('xsmtpsib-')) {
    console.error(
      'BREVO_API_KEY tiene formato SMTP (xsmtpsib-...). Genera una API Key v3 (xkeysib-...) en Brevo > SMTP & API > API Keys.',
    );
  }

  return new BrevoEmailProvider(apiKey, fromEmail, fromName);
}
