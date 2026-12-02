export interface RenderedEmail {
  subject: string;
  html: string;
  text: string;
}

const COLORS = {
  cosmicBg: '#1C197F',
  cosmicBgOuter: '#0E0A2A',
  surfaceNight: '#2B2170',
  borderNight: '#4C40B0',
  brandPink: '#F74687',
  brandPinkShadow: '#C4235F',
  brandPurple: '#5C58EA',
  brandCyan: '#45DCE2',
  brandYellow: '#FFC13D',
  brandGreen: '#1CD98A',
  surfaceWhite: '#FFFFFF',
  inkNavy: '#12248F',
  lavenderBg: '#F1ECFF',
  lavenderBorder: '#CDC7FF',
  textLight: '#D6CFFF',
  textSoft: '#5B5F9E',
} as const;

const FONT_DISPLAY = "'Fredoka', 'Trebuchet MS', Arial, sans-serif";
const FONT_BODY = "'Nunito', 'Segoe UI', Arial, sans-serif";

function escapeHtml(input: string): string {
  return input
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
}

function renderOtpDigitsGrid(code: string, accentColor: string): string {
  const digits = code.replace(/\D/g, '').padStart(6, '0').slice(0, 6).split('');
  const cells = digits
    .map(
      (digit) => `
      <td align="center" valign="middle" style="padding: 0 4px;">
        <div style="width: 44px; height: 54px; line-height: 54px; background-color: ${COLORS.surfaceWhite}; border: 2px solid ${COLORS.inkNavy}; border-bottom: 4px solid ${COLORS.inkNavy}; border-radius: 14px; font-family: ${FONT_DISPLAY}; font-size: 28px; font-weight: 700; color: ${COLORS.inkNavy}; text-align: center;">
          ${escapeHtml(digit)}
        </div>
      </td>`,
    )
    .join('');

  return `
  <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin: 22px 0;">
    <tr>
      <td align="center" style="background-color: ${COLORS.lavenderBg}; border: 2px solid ${COLORS.lavenderBorder}; border-top: 5px solid ${accentColor}; border-radius: 20px; padding: 22px 12px 18px 12px;">
        <div style="font-family: ${FONT_BODY}; font-size: 12px; font-weight: 800; letter-spacing: 1.4px; text-transform: uppercase; color: ${COLORS.textSoft}; margin-bottom: 14px;">
          TU CÓDIGO DE 6 DÍGITOS
        </div>
        <table role="presentation" cellpadding="0" cellspacing="0" border="0" align="center">
          <tr>${cells}</tr>
        </table>
        <div style="margin-top: 14px; font-family: ${FONT_BODY}; font-size: 13px; color: ${COLORS.textSoft};">
          Código para copiar: <strong style="color: ${COLORS.inkNavy}; letter-spacing: 2px;">${escapeHtml(code)}</strong>
        </div>
      </td>
    </tr>
  </table>`;
}

function renderCtaButton(label: string, href: string): string {
  return `
  <table role="presentation" cellpadding="0" cellspacing="0" border="0" align="center" style="margin: 24px auto 8px auto;">
    <tr>
      <td align="center" bgcolor="${COLORS.brandPink}" style="border-radius: 18px; border-bottom: 4px solid ${COLORS.brandPinkShadow};">
        <a href="${escapeHtml(href)}" target="_blank" rel="noopener noreferrer" style="display: inline-block; padding: 15px 30px; font-family: ${FONT_DISPLAY}; font-size: 17px; font-weight: 700; color: ${COLORS.surfaceWhite}; text-decoration: none; border-radius: 18px;">
          ${escapeHtml(label)} &#8594;
        </a>
      </td>
    </tr>
  </table>`;
}

function renderCosmicLayout(params: {
  preheader: string;
  badgeText: string;
  badgeBg: string;
  badgeColor: string;
  heroTitle: string;
  heroSubtitle: string;
  cardContentHtml: string;
  footerNote: string;
  appUrl: string;
}): string {
  const logoUrl = `${params.appUrl}/assets/assets/images/logo_puente_estelar.png`;

  return `<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <meta name="color-scheme" content="light only" />
  <title>Puente Estelar</title>
  <link rel="preconnect" href="https://fonts.googleapis.com" />
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
  <link href="https://fonts.googleapis.com/css2?family=Fredoka:wght@600;700&family=Nunito:wght@500;700;800&display=swap" rel="stylesheet" />
</head>
<body style="margin: 0; padding: 0; background-color: ${COLORS.cosmicBgOuter}; font-family: ${FONT_BODY}; -webkit-font-smoothing: antialiased;">
  <div style="display: none; max-height: 0; overflow: hidden; opacity: 0; mso-hide: all;">
    ${escapeHtml(params.preheader)}
  </div>

  <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="background-color: ${COLORS.cosmicBgOuter}; padding: 28px 12px 36px 12px;">
    <tr>
      <td align="center">
        <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="max-width: 560px; background-color: ${COLORS.cosmicBg}; border-radius: 32px; border: 2px solid ${COLORS.borderNight}; overflow: hidden;">
          <!-- Cosmic header -->
          <tr>
            <td align="center" style="padding: 28px 24px 20px 24px; background: linear-gradient(180deg, ${COLORS.cosmicBg} 0%, ${COLORS.surfaceNight} 100%);">
              <div style="margin-bottom: 14px;">
                <img src="${escapeHtml(logoUrl)}" alt="Puente Estelar" width="190" style="display: block; margin: 0 auto; max-width: 190px; height: auto; font-family: ${FONT_DISPLAY}; font-size: 24px; font-weight: 700; color: ${COLORS.brandYellow};" />
              </div>
              <div style="display: inline-block; background-color: ${params.badgeBg}; color: ${params.badgeColor}; font-family: ${FONT_DISPLAY}; font-size: 13px; font-weight: 700; padding: 6px 14px; border-radius: 999px; margin-bottom: 14px;">
                &#10022; ${escapeHtml(params.badgeText)} &#10022;
              </div>
              <h1 style="margin: 0 0 10px 0; font-family: ${FONT_DISPLAY}; font-size: 30px; line-height: 1.15; font-weight: 700; color: ${COLORS.surfaceWhite};">
                ${escapeHtml(params.heroTitle)}
              </h1>
              <p style="margin: 0 auto; max-width: 420px; font-family: ${FONT_BODY}; font-size: 15px; line-height: 1.45; color: ${COLORS.textLight};">
                ${escapeHtml(params.heroSubtitle)}
              </p>
            </td>
          </tr>

          <!-- Main white tactile card -->
          <tr>
            <td style="padding: 4px 20px 24px 20px;">
              <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="background-color: ${COLORS.surfaceWhite}; border-radius: 26px; border: 3px solid ${COLORS.inkNavy}; border-bottom: 7px solid ${COLORS.inkNavy};">
                <tr>
                  <td style="padding: 26px 24px; font-family: ${FONT_BODY}; font-size: 15px; line-height: 1.55; color: ${COLORS.inkNavy};">
                    ${params.cardContentHtml}
                  </td>
                </tr>
              </table>
            </td>
          </tr>

          <!-- Footer -->
          <tr>
            <td align="center" style="padding: 0 24px 26px 24px;">
              <p style="margin: 0 0 8px 0; font-family: ${FONT_BODY}; font-size: 12.5px; line-height: 1.45; color: ${COLORS.textLight};">
                ${escapeHtml(params.footerNote)}
              </p>
              <p style="margin: 0; font-family: ${FONT_BODY}; font-size: 12px; color: #9F97E8;">
                Puente Estelar &bull; Lengua de Se&ntilde;as Colombiana y espa&ntilde;ol en familia
              </p>
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>`;
}

export function renderVerifyEmailTemplate(params: {
  name: string;
  code: string;
  expiresMinutes: number;
  appUrl: string;
}): RenderedEmail {
  const safeName = escapeHtml(params.name);
  const subject = `${params.code} es tu código de verificación — Puente Estelar`;

  const cardContentHtml = `
    <p style="margin: 0 0 12px 0; font-size: 16px;">
      Hola <strong>${safeName}</strong>,
    </p>
    <p style="margin: 0; color: ${COLORS.textSoft};">
      Para activar tu cuenta y comenzar el viaje en familia, ingresa este código en la pantalla de verificación de Puente Estelar:
    </p>
    ${renderOtpDigitsGrid(params.code, COLORS.brandYellow)}
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="background-color: #FFF9EB; border: 1.5px solid ${COLORS.brandYellow}; border-radius: 14px;">
      <tr>
        <td style="padding: 12px 14px; font-size: 13px; color: ${COLORS.inkNavy};">
          <strong>Expira en ${params.expiresMinutes} minutos.</strong> Por seguridad, no compartas este código con nadie.
        </td>
      </tr>
    </table>
  `;

  const html = renderCosmicLayout({
    preheader: `Tu código de verificación de Puente Estelar es ${params.code}`,
    badgeText: 'VERIFICACIÓN DE CUENTA',
    badgeBg: COLORS.brandYellow,
    badgeColor: COLORS.inkNavy,
    heroTitle: '¡Confirma tu pasaporte estelar!',
    heroSubtitle:
      'Estás a un paso de explorar un universo lleno de aprendizaje junto a tu equipo.',
    cardContentHtml,
    footerNote:
      'Si no creaste una cuenta en Puente Estelar, puedes ignorar este correo con tranquilidad.',
    appUrl: params.appUrl,
  });

  const text = [
    `Hola ${params.name},`,
    '',
    `Tu código de verificación en Puente Estelar es: ${params.code}`,
    `Este código expira en ${params.expiresMinutes} minutos.`,
    '',
    'Ingrésalo en la app para activar tu cuenta y comenzar tu misión.',
    'Si no creaste una cuenta en Puente Estelar, ignora este correo.',
  ].join('\n');

  return { subject, html, text };
}

export function renderPasswordResetTemplate(params: {
  name: string;
  code: string;
  expiresMinutes: number;
  appUrl: string;
}): RenderedEmail {
  const safeName = escapeHtml(params.name);
  const subject = `${params.code} — Código para recuperar tu contraseña en Puente Estelar`;

  const cardContentHtml = `
    <p style="margin: 0 0 12px 0; font-size: 16px;">
      Hola <strong>${safeName}</strong>,
    </p>
    <p style="margin: 0; color: ${COLORS.textSoft};">
      Recibimos una solicitud para cambiar la contraseña de tu cuenta. Escribe este código en la app para crear una nueva contraseña:
    </p>
    ${renderOtpDigitsGrid(params.code, COLORS.brandCyan)}
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="background-color: #ECFDFF; border: 1.5px solid ${COLORS.brandCyan}; border-radius: 14px;">
      <tr>
        <td style="padding: 12px 14px; font-size: 13px; color: ${COLORS.inkNavy};">
          <strong>Válido por ${params.expiresMinutes} minutos.</strong> Si no solicitaste este cambio, ignora el mensaje y tu contraseña seguirá intacta.
        </td>
      </tr>
    </table>
  `;

  const html = renderCosmicLayout({
    preheader: `Usa el código ${params.code} para restablecer tu contraseña en Puente Estelar`,
    badgeText: 'RECUPERACIÓN DE CONTRASEÑA',
    badgeBg: COLORS.brandCyan,
    badgeColor: COLORS.inkNavy,
    heroTitle: '¿Olvidaste tu contraseña?',
    heroSubtitle:
      'No pasa nada, viajero. Aquí tienes tu código para volver a tu nave.',
    cardContentHtml,
    footerNote:
      'Este código solo funciona una vez y nunca te lo pediremos por teléfono o chat.',
    appUrl: params.appUrl,
  });

  const text = [
    `Hola ${params.name},`,
    '',
    `Tu código para recuperar la contraseña de Puente Estelar es: ${params.code}`,
    `Este código expira en ${params.expiresMinutes} minutos.`,
    '',
    'Si no pediste restablecer tu contraseña, ignora este correo.',
  ].join('\n');

  return { subject, html, text };
}

export function renderWelcomeTemplate(params: {
  name: string;
  appUrl: string;
}): RenderedEmail {
  const safeName = escapeHtml(params.name);
  const subject = '¡Bienvenido a Puente Estelar! Tu misión ya despegó';

  const cardContentHtml = `
    <p style="margin: 0 0 12px 0; font-size: 16px;">
      ¡Hola <strong>${safeName}</strong>!
    </p>
    <p style="margin: 0 0 18px 0; color: ${COLORS.textSoft};">
      Tu cuenta ya está verificada y lista. Puente Estelar acompaña a cuidadores y niños en el aprendizaje conjunto de la <strong>Lengua de Señas Colombiana (LSC)</strong> y el español.
    </p>

    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="background-color: ${COLORS.lavenderBg}; border: 2px solid ${COLORS.lavenderBorder}; border-radius: 18px; margin-bottom: 10px;">
      <tr>
        <td style="padding: 16px 18px;">
          <div style="font-family: ${FONT_DISPLAY}; font-size: 15px; font-weight: 700; color: ${COLORS.inkNavy}; margin-bottom: 10px;">
            Tu ruta de despegue:
          </div>
          <p style="margin: 0 0 8px 0; font-size: 14px; color: ${COLORS.inkNavy};">
            <strong style="color: ${COLORS.brandPink};">1.</strong> Mira el tutorial corto para conocer el modo enseñanza y repaso.
          </p>
          <p style="margin: 0 0 8px 0; font-size: 14px; color: ${COLORS.inkNavy};">
            <strong style="color: ${COLORS.brandPurple};">2.</strong> Personaliza el avatar del cuidador y del niño.
          </p>
          <p style="margin: 0; font-size: 14px; color: ${COLORS.inkNavy};">
            <strong style="color: #0A9096;">3.</strong> Completa el primer nivel en Planeta Familia para ganar tu primera insignia.
          </p>
        </td>
      </tr>
    </table>

    ${renderCtaButton('Abrir Puente Estelar', params.appUrl)}
  `;

  const html = renderCosmicLayout({
    preheader: `¡Cuenta verificada! Todo está listo para empezar tu viaje en Puente Estelar.`,
    badgeText: 'CUENTA ACTIVADA',
    badgeBg: COLORS.brandGreen,
    badgeColor: COLORS.inkNavy,
    heroTitle: '¡Bienvenido a bordo, viajero!',
    heroSubtitle:
      'Nos alegra muchísimo que empieces esta aventura de comunicación en familia.',
    cardContentHtml,
    footerNote:
      'Recibes este correo porque acabas de verificar tu cuenta en Puente Estelar.',
    appUrl: params.appUrl,
  });

  const text = [
    `¡Hola ${params.name}!`,
    '',
    '¡Bienvenido a Puente Estelar! Tu cuenta ya está verificada.',
    '',
    'Tu ruta de despegue:',
    '1. Mira el tutorial corto para conocer los modos de enseñanza y repaso.',
    '2. Personaliza el avatar del cuidador y del niño.',
    '3. Completa el primer nivel en Planeta Familia para ganar tu primera insignia.',
    '',
    `Entra aquí: ${params.appUrl}`,
  ].join('\n');

  return { subject, html, text };
}

export function renderInvitationTemplate(params: {
  inviterName: string;
  recipientName?: string;
  personalMessage?: string;
  appUrl: string;
}): RenderedEmail {
  const safeInviter = escapeHtml(params.inviterName);
  const greeting = params.recipientName?.trim()
    ? `Hola <strong>${escapeHtml(params.recipientName.trim())}</strong>,`
    : '¡Hola!';
  const signupUrl = `${params.appUrl}/auth?tab=signup`;
  const subject = `${params.inviterName} te invita a explorar Puente Estelar`;

  const personalMessageBlock = params.personalMessage?.trim()
    ? `
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin: 16px 0; background-color: ${COLORS.lavenderBg}; border-left: 5px solid ${COLORS.brandPink}; border-radius: 14px;">
      <tr>
        <td style="padding: 14px 16px; font-size: 14.5px; font-style: italic; color: ${COLORS.inkNavy};">
          &ldquo;${escapeHtml(params.personalMessage.trim())}&rdquo;
          <div style="margin-top: 6px; font-style: normal; font-size: 12.5px; font-weight: 800; color: ${COLORS.textSoft};">
            &mdash; ${safeInviter}
          </div>
        </td>
      </tr>
    </table>`
    : '';

  const cardContentHtml = `
    <p style="margin: 0 0 12px 0; font-size: 16px;">
      ${greeting}
    </p>
    <p style="margin: 0 0 12px 0; color: ${COLORS.textSoft};">
      <strong style="color: ${COLORS.inkNavy};">${safeInviter}</strong> te envió una invitación especial para descubrir <strong style="color: ${COLORS.inkNavy};">Puente Estelar</strong>, la experiencia interactiva para aprender Lengua de Señas Colombiana (LSC) y español en familia a través de planetas, avatares y misiones.
    </p>
    ${personalMessageBlock}
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin-top: 14px; background-color: #F4FAFF; border: 1.5px solid ${COLORS.brandCyan}; border-radius: 16px;">
      <tr>
        <td style="padding: 14px 16px; font-size: 13.5px; color: ${COLORS.inkNavy};">
          <strong>Gratis para comenzar:</strong> crea tu equipo, personaliza tus alienígenas y desbloquea insignias practicando juntos cada día.
        </td>
      </tr>
    </table>
    ${renderCtaButton('Aceptar invitación', signupUrl)}
  `;

  const html = renderCosmicLayout({
    preheader: `${params.inviterName} te invitó a conocer Puente Estelar.`,
    badgeText: 'INVITACIÓN ESTELAR',
    badgeBg: COLORS.brandPink,
    badgeColor: COLORS.surfaceWhite,
    heroTitle: '¡Tienes una invitación cósmica!',
    heroSubtitle: `${params.inviterName} quiere compartir contigo el universo de Puente Estelar.`,
    cardContentHtml,
    footerNote: `Esta invitación fue enviada por ${params.inviterName} desde Puente Estelar. Si no esperabas este correo, puedes ignorarlo.`,
    appUrl: params.appUrl,
  });

  const textLines = [
    params.recipientName?.trim()
      ? `Hola ${params.recipientName.trim()},`
      : '¡Hola!',
    '',
    `${params.inviterName} te invita a conocer Puente Estelar, la experiencia para aprender Lengua de Señas Colombiana (LSC) y español en familia.`,
  ];
  if (params.personalMessage?.trim()) {
    textLines.push('', `Mensaje de ${params.inviterName}: "${params.personalMessage.trim()}"`);
  }
  textLines.push('', `Crea tu cuenta gratis aquí: ${signupUrl}`);

  return { subject, html, text: textLines.join('\n') };
}
