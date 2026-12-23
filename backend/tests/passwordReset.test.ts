/**
 * Ponta a ponta da recuperação de senha: pedido → e-mail → código → senha nova → entrar.
 * O e-mail é lido de `emulatorMail`, onde a Function o deixa no Emulator (shared/mailer.ts).
 *
 * Rode a partir de backend/tests com: npm run test:e2e
 */
import { describe, expect, it } from "vitest";

import { PROJECT, chamar, texto } from "./e2e-helpers";

const AUTH = "http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1";
const FIRESTORE = `http://127.0.0.1:8180/v1/projects/${PROJECT}/databases/(default)/documents`;

async function auth(caminho: string, corpo: unknown) {
  const r = await fetch(`${AUTH}/${caminho}?key=demo`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(corpo),
  });
  return (await r.json()) as { idToken?: string; email?: string; error?: { message: string } };
}

const novoEmail = (apelido: string) => `${apelido}${Date.now()}${Math.floor(Math.random() * 1000)}@clippo.test`;

async function criarContaCom(email: string, password: string) {
  const conta = await auth("accounts:signUp", { email, password, returnSecureToken: true });
  if (!conta.idToken) throw new Error(JSON.stringify(conta));
}

const entrar = (email: string, password: string) =>
  auth("accounts:signInWithPassword", { email, password, returnSecureToken: true });

/** Os e-mails que "chegaram" para o endereço. */
async function emailsPara(email: string) {
  const r = await fetch(`${FIRESTORE}/emulatorMail?pageSize=300`, { headers: { Authorization: "Bearer owner" } });
  const body = (await r.json()) as { documents?: { fields: Record<string, any> }[] };
  return (body.documents ?? []).map((d) => d.fields).filter((f) => texto(f.to) === email);
}

async function codigoPara(email: string): Promise<string> {
  const [mail] = await emailsPara(email);
  return texto(mail?.text)!.match(/^[0-9]{6}$/m)![0];
}

/** Um código com certeza diferente do certo. */
const outroCodigo = (codigo: string) => String((Number(codigo) + 1) % 1_000_000).padStart(6, "0");

describe("recuperação de senha", () => {
  it("do pedido até entrar com a senha nova, com o código valendo uma vez só", async () => {
    const email = novoEmail("rita");
    await criarContaCom(email, "Velha123");

    const pedido = await chamar("requestPasswordReset", null, { email: `  ${email.toUpperCase()} ` });
    expect(pedido.status).toBe(200);
    expect(pedido.result).toEqual({ resendInSeconds: 60 });

    const code = await codigoPara(email);
    const certo = await chamar("verifyPasswordResetCode", null, { email, code: `${code.slice(0, 3)} ${code.slice(3)}` });
    expect(certo.status).toBe(200);
    expect(Object.keys(certo.result)).toEqual(["oobCode"]);

    const repetido = await chamar("verifyPasswordResetCode", null, { email, code });
    expect(repetido.error?.message).toBe("Esse código não vale mais. Peça outro.");

    // O mesmo que o app faz com confirmPasswordReset.
    const troca = await auth("accounts:resetPassword", { oobCode: certo.result.oobCode, newPassword: "Nova12345" });
    expect(troca.email).toBe(email);
    expect((await entrar(email, "Velha123")).error).toBeDefined();
    expect((await entrar(email, "Nova12345")).idToken).toBeDefined();
  });

  it("sem conta: a mesma resposta, a mesma espera e nenhum e-mail", async () => {
    const comConta = novoEmail("leo");
    const semConta = novoEmail("ninguem");
    await criarContaCom(comConta, "Velha123");

    const medir = async (email: string) => {
      const inicio = Date.now();
      const r = await chamar("requestPasswordReset", null, { email });
      return { r, ms: Date.now() - inicio };
    };
    const [a, b] = await Promise.all([medir(comConta), medir(semConta)]);
    expect(b.r).toEqual(a.r);
    expect(Math.min(a.ms, b.ms)).toBeGreaterThanOrEqual(2900);
    expect(await emailsPara(semConta)).toHaveLength(0);

    const [erroA, erroB] = await Promise.all([
      codigoPara(comConta).then((code) =>
        chamar("verifyPasswordResetCode", null, { email: comConta, code: outroCodigo(code) }),
      ),
      chamar("verifyPasswordResetCode", null, { email: semConta, code: "123456" }),
    ]);
    expect(erroB).toEqual(erroA);
    expect(erroA.error?.message).toBe("Código errado. Confira o e-mail mais recente.");

    const deNovo = await chamar("requestPasswordReset", null, { email: semConta });
    expect(deNovo.error?.status).toBe("RESOURCE_EXHAUSTED");
  });

  it("dois pedidos juntos mandam um e-mail só; o segundo diz quanto esperar", async () => {
    const email = novoEmail("duda");
    await criarContaCom(email, "Velha123");
    const respostas = await Promise.all([1, 2].map(() => chamar("requestPasswordReset", null, { email })));
    expect(respostas.map((r) => r.status).sort()).toEqual([200, 429]);
    const recusado = respostas.find((r) => r.status === 429)!;
    const details = recusado.error?.details as { reason?: string; retryAfterSeconds?: number };
    expect(details.reason).toBe("cooldown");
    expect(details.retryAfterSeconds).toBeGreaterThan(0);
    expect(details.retryAfterSeconds).toBeLessThanOrEqual(60);
    expect(await emailsPara(email)).toHaveLength(1);
  });

  it("tentativas simultâneas contam uma a uma: 5 erradas travam até o código certo", async () => {
    const email = novoEmail("caio");
    await criarContaCom(email, "Velha123");
    await chamar("requestPasswordReset", null, { email });
    const code = await codigoPara(email);
    // De duas em duas: o Emulator abre um processo por chamada simultânea.
    const erradas = [];
    for (let par = 0; par < 3; par++) {
      erradas.push(
        ...(await Promise.all(
          [1, 2].map(() => chamar("verifyPasswordResetCode", null, { email, code: outroCodigo(code) })),
        )),
      );
    }
    const motivos = erradas.map((r) => (r.error?.details as { reason?: string }).reason);
    expect(motivos.filter((m) => m === "wrong")).toHaveLength(4);
    expect(motivos.filter((m) => m === "exhausted")).toHaveLength(2);

    const certo = await chamar("verifyPasswordResetCode", null, { email, code });
    expect(certo.error?.message).toBe("Muitas tentativas erradas. Peça outro código.");
    expect(certo.error?.details?.field).toBe("code");
  });

  it("valida o e-mail e o código como o app", async () => {
    const email = await chamar("requestPasswordReset", null, { email: "nome@g" });
    expect(email.error?.message).toBe("Esse e-mail não parece válido.");
    expect(email.error?.details?.field).toBe("email");
    const code = await chamar("verifyPasswordResetCode", null, { email: "a@clippo.test", code: "12a456" });
    expect(code.error?.message).toBe("O código tem 6 números.");
    expect(code.error?.details?.field).toBe("code");
  });
});
