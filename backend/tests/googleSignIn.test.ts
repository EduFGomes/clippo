/**
 * Entrar com Google no Emulator: conta nova, conta que já existia com senha no mesmo e-mail e
 * recuperação de senha de quem só entra com Google.
 *
 * O Auth do Emulator aceita um id_token de mentira (JSON), então nenhuma conta Google de verdade é
 * usada. O Emulator imita as regras do Firebase; o projeto real ainda é conferido à mão.
 *
 * Rode a partir de backend/tests com: npm run test:e2e
 */
import { describe, expect, it } from "vitest";

import { PROJECT, type Conta, chamar, ler, texto } from "./e2e-helpers";

const AUTH = "http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1";
const FIRESTORE = `http://127.0.0.1:8180/v1/projects/${PROJECT}/databases/(default)/documents`;
const FOTO = "https://lh3.googleusercontent.com/a/foto-de-teste=s96-c";

interface RespostaAuth {
  localId?: string;
  idToken?: string;
  isNewUser?: boolean;
  error?: { message: string };
}

async function auth(caminho: string, corpo: unknown): Promise<RespostaAuth> {
  const r = await fetch(`${AUTH}/${caminho}?key=demo`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(corpo),
  });
  return (await r.json()) as RespostaAuth;
}

const sufixo = () => `${Date.now() % 10_000_000}${Math.floor(Math.random() * 1000)}`;
const novoEmail = (apelido: string) => `${apelido}${sufixo()}@clippo.test`;

/** O mesmo que `signInWithCredential(GoogleAuthProvider.credential(idToken: ...))` no app. */
function entrarComGoogle(email: string, name = "Rafa Costa") {
  const idToken = JSON.stringify({ sub: `google-${email}`, email, email_verified: true, name, picture: FOTO });
  return auth("accounts:signInWithIdp", {
    postBody: `id_token=${encodeURIComponent(idToken)}&providerId=google.com`,
    requestUri: "http://localhost",
    returnSecureToken: true,
  });
}

const criarComSenha = (email: string, password: string) =>
  auth("accounts:signUp", { email, password, returnSecureToken: true });
const entrarComSenha = (email: string, password: string) =>
  auth("accounts:signInWithPassword", { email, password, returnSecureToken: true });

const conta = (r: RespostaAuth): Conta => {
  if (!r.localId || !r.idToken) throw new Error(JSON.stringify(r));
  return { uid: r.localId, token: r.idToken };
};

async function completarPerfil(dono: Conta, name: string) {
  const username = `g${sufixo()}`;
  const r = await chamar("completeProfile", dono, { name, username, birthDate: "2000-01-01" });
  expect(r.status).toBe(200);
  return username;
}

/** "Esqueci a senha" inteiro, como o app faz. */
async function recuperarSenha(email: string, newPassword: string) {
  expect((await chamar("requestPasswordReset", null, { email })).status).toBe(200);
  const r = await fetch(`${FIRESTORE}/emulatorMail?pageSize=300`, { headers: { Authorization: "Bearer owner" } });
  const { documents = [] } = (await r.json()) as { documents?: { fields: Record<string, any> }[] };
  const mail = documents.map((d) => d.fields).find((f) => texto(f.to) === email);
  const code = texto(mail?.text)!.match(/^[0-9]{6}$/m)![0];
  const certo = await chamar("verifyPasswordResetCode", null, { email, code });
  expect(certo.status).toBe(200);
  const troca = await auth("accounts:resetPassword", { oobCode: certo.result.oobCode, newPassword });
  expect(troca.error).toBeUndefined();
}

describe("entrar com Google", () => {
  it("conta nova: o perfil nasce com a foto do Google, e entrar de novo é a mesma conta", async () => {
    const email = novoEmail("nova");
    const primeira = await entrarComGoogle(email);
    expect(primeira.isNewUser).toBe(true);
    const dono = conta(primeira);
    await completarPerfil(dono, "Rafinha");

    const perfil = await ler(`users/${dono.uid}`, dono);
    expect(texto(perfil?.name)).toBe("Rafinha"); // o nome editado, não o do Google
    expect(texto(perfil?.photoUrl)).toBe(FOTO);
    expect(conta(await entrarComGoogle(email)).uid).toBe(dono.uid);
  });

  it("e-mail que o Clippo não aceita é recusado também pelo Google", async () => {
    const recusado = await entrarComGoogle(`nome${sufixo()}@g`);
    expect(recusado.idToken).toBeUndefined();
    expect(recusado.error?.message).toContain("BLOCKING_FUNCTION_ERROR_RESPONSE");
  });

  it("mesmo e-mail de uma conta com senha: mesmo uid e perfil, mas a senha deixa de valer", async () => {
    const email = novoEmail("junta");
    const antes = conta(await criarComSenha(email, "Velha123"));
    const username = await completarPerfil(antes, "Rita");

    const depois = conta(await entrarComGoogle(email));
    expect(depois.uid).toBe(antes.uid);
    const perfil = await ler(`users/${depois.uid}`, depois);
    expect(texto(perfil?.username)).toBe(username);
    expect(texto(perfil?.name)).toBe("Rita");
    expect((await entrarComSenha(email, "Velha123")).error).toBeDefined();

    // "Esqueci a senha" devolve a senha, sem perder o Google.
    await recuperarSenha(email, "Nova12345");
    expect(conta(await entrarComSenha(email, "Nova12345")).uid).toBe(antes.uid);
    expect(conta(await entrarComGoogle(email)).uid).toBe(antes.uid);
    expect(conta(await entrarComSenha(email, "Nova12345")).uid).toBe(antes.uid); // e ela continua valendo
  });

  it('"Esqueci a senha" numa conta só do Google cria uma senha, e os dois jeitos entram', async () => {
    const email = novoEmail("so-google");
    const { uid } = conta(await entrarComGoogle(email));
    await recuperarSenha(email, "Nova12345");
    expect(conta(await entrarComSenha(email, "Nova12345")).uid).toBe(uid);
    expect(conta(await entrarComGoogle(email)).uid).toBe(uid);
    expect(conta(await entrarComSenha(email, "Nova12345")).uid).toBe(uid);
  });
});
