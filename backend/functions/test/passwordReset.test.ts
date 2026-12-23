import { describe, expect, it } from "vitest";

import {
  type ResetState,
  checkCode,
  hashCode,
  newCode,
  planSend,
  resetId,
  unmatchableHash,
} from "../src/users/passwordReset";
import { passwordResetEmail } from "../src/users/passwordResetEmail";

const KEY = "chave-de-teste";
const ID = resetId(KEY, "ana@clippo.test");
const T0 = Date.parse("2026-12-22T12:00:00Z");
const SECOND = 1000;
const MINUTE = 60 * SECOND;

const hash = (code: string) => hashCode(KEY, ID, code);
function sent(code: string, at = T0, current: ResetState | null = null): ResetState {
  const r = planSend(current, hash(code), at);
  if (!r.ok) throw new Error(r.reason);
  return r.state;
}

describe("código e HMAC", () => {
  it("o código tem sempre 6 números", () => {
    for (let i = 0; i < 2000; i++) expect(newCode()).toMatch(/^[0-9]{6}$/);
  });

  it("nem o e-mail nem o código aparecem no que é guardado", () => {
    expect(ID).toMatch(/^[0-9a-f]{64}$/);
    expect(hash("123456")).toMatch(/^[0-9a-f]{64}$/);
  });

  it("muda com a chave, com o e-mail e com o código", () => {
    const outro = resetId(KEY, "beto@clippo.test");
    expect(resetId("outra-chave", "ana@clippo.test")).not.toBe(ID);
    expect(hashCode(KEY, outro, "123456")).not.toBe(hash("123456"));
    expect(hash("123457")).not.toBe(hash("123456"));
  });
});

describe("planSend", () => {
  it("espera 60 s entre envios, dizendo quanto falta", () => {
    const state = sent("111111");
    expect(planSend(state, hash("222222"), T0 + 18 * SECOND)).toEqual({
      ok: false,
      reason: "cooldown",
      retryAfterSeconds: 42,
    });
    expect(planSend(state, hash("222222"), T0 + 60 * SECOND).ok).toBe(true);
  });

  it("no máximo 5 por hora; depois de uma hora libera", () => {
    let state: ResetState | null = null;
    for (let i = 0; i < 5; i++) state = sent("111111", T0 + i * MINUTE, state);
    expect(planSend(state, hash("222222"), T0 + 10 * MINUTE)).toEqual({
      ok: false,
      reason: "hourly",
      retryAfterSeconds: 50 * 60,
    });
    expect(planSend(state, hash("222222"), T0 + 60 * MINUTE).ok).toBe(true);
  });

  it("código novo zera as tentativas e derruba o anterior", () => {
    const old = checkCode(sent("111111"), hash("000000"), T0 + SECOND).state;
    const state = sent("222222", T0 + MINUTE, old);
    expect(state.attempts).toBe(0);
    expect(checkCode(state, hash("111111"), T0 + MINUTE).outcome).toBe("wrong");
    expect(checkCode(state, hash("222222"), T0 + MINUTE).outcome).toBe("ok");
  });
});

describe("checkCode", () => {
  it("certo vale uma vez só", () => {
    const first = checkCode(sent("123456"), hash("123456"), T0 + MINUTE);
    expect(first.outcome).toBe("ok");
    expect(checkCode(first.state, hash("123456"), T0 + MINUTE).outcome).toBe("expired");
  });

  it("vence em 10 minutos", () => {
    expect(checkCode(sent("123456"), hash("123456"), T0 + 10 * MINUTE - 1).outcome).toBe("ok");
    expect(checkCode(sent("123456"), hash("123456"), T0 + 10 * MINUTE).outcome).toBe("expired");
  });

  it("na 5ª errada trava, e nem o código certo passa mais", () => {
    let state: ResetState | null = sent("123456");
    const outcomes = [];
    for (let i = 0; i < 5; i++) {
      const r = checkCode(state, hash("000000"), T0 + SECOND);
      outcomes.push(r.outcome);
      state = r.state;
    }
    expect(outcomes).toEqual(["wrong", "wrong", "wrong", "wrong", "exhausted"]);
    expect(checkCode(state, hash("123456"), T0 + SECOND).outcome).toBe("exhausted");
  });

  it("sem pedido nenhum, não vale", () => {
    expect(checkCode(null, hash("123456"), T0).outcome).toBe("expired");
  });

  it("e-mail sem conta: erra como qualquer código errado", () => {
    const state = { ...sent("123456"), codeHash: unmatchableHash() };
    expect(checkCode(state, hash("123456"), T0 + SECOND).outcome).toBe("wrong");
  });
});

describe("e-mail do código", () => {
  const mail = passwordResetEmail("004217");

  it("leva o código, a validade e o aviso nas duas versões", () => {
    for (const body of [mail.text, mail.html]) {
      expect(body).toContain("004217");
      expect(body).toContain("Ele vale por 10 minutos.");
      expect(body).toContain("Se não foi você, ignore este e-mail");
    }
    expect(mail.text).not.toContain("<");
  });

  it("o assunto não mostra o código (aparece na tela bloqueada)", () => {
    expect(mail.subject).not.toContain("004217");
  });
});
