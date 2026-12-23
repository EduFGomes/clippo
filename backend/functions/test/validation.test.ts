import { describe, expect, it } from "vitest";

import {
  PASSWORD_POLICY,
  ValidationError,
  checkProfilePhoto,
  normalizeBirthDate,
  normalizeProfilePhotoRequest,
  normalizeEmail,
  normalizeName,
  normalizeProfileUpdate,
  normalizeResetCode,
  normalizeSessionLocation,
  normalizeSessionName,
  normalizeUsername,
  usernameKey,
} from "../src/users/validation";

describe("normalizeUsername", () => {
  it("tira o @ e os espaços das pontas, e guarda as maiúsculas", () => {
    expect(normalizeUsername("  @Rafa_10 ")).toBe("Rafa_10");
  });

  it('"Rafa" e "rafa" são o mesmo nome: a trava é em minúsculas', () => {
    expect(usernameKey("Rafa_10")).toBe("rafa_10");
    expect(usernameKey("RAFA_10")).toBe(usernameKey("rafa_10"));
  });

  it("aceita ponto no meio", () => {
    expect(normalizeUsername("rafa.silva")).toBe("rafa.silva");
  });

  it.each(["ra", "a".repeat(21), "rafa silva", "rafá", ".rafa", "rafa.", "ra..fa", "RAFÁ", "\u212Aafa", 42])(
    "recusa %s",
    (value) => {
      expect(() => normalizeUsername(value)).toThrow(ValidationError);
    },
  );
});

describe("normalizeName", () => {
  it("junta espaços repetidos", () => {
    expect(normalizeName("  Rafael   Silva ")).toBe("Rafael Silva");
  });

  it("recusa nome vazio ou longo demais", () => {
    expect(() => normalizeName("   ")).toThrow(ValidationError);
    expect(() => normalizeName("a".repeat(51))).toThrow(ValidationError);
  });
});

describe("normalizeBirthDate", () => {
  const today = new Date(Date.UTC(2026, 9, 13)); // 13/10/2026

  it("aceita uma data válida no passado", () => {
    expect(normalizeBirthDate("2001-02-28", today)).toBe("2001-02-28");
  });

  it.each(["2001-02-30", "2027-01-01", "1899-12-31", "13/10/2001", ""])("recusa %s", (value) => {
    expect(() => normalizeBirthDate(value, today)).toThrow(ValidationError);
  });

  // Os mesmos casos de app/test/input_validation_test.dart.
  it("idade mínima de 13 anos: faz 13 hoje entra, um dia antes não", () => {
    expect(normalizeBirthDate("2013-10-13", today)).toBe("2013-10-13");
    for (const value of ["2013-10-14", "2026-10-13"]) {
      expect(() => normalizeBirthDate(value, today)).toThrow(
        "Você precisa ter pelo menos 13 anos para usar o Clippo.",
      );
    }
  });
});

// Os mesmos casos de validateProfilePhoto em app/test/input_validation_test.dart.
describe("foto do perfil", () => {
  it("aceita JPEG ou PNG de até 2 MB", () => {
    expect(() => checkProfilePhoto(1, "image/jpeg")).not.toThrow();
    expect(() => checkProfilePhoto(2 * 1024 * 1024, "image/png")).not.toThrow();
  });

  it("recusa outro tipo, vazia ou acima de 2 MB", () => {
    expect(() => checkProfilePhoto(100, "image/gif")).toThrow("Use uma foto em JPEG ou PNG.");
    expect(() => checkProfilePhoto(100, undefined)).toThrow("Use uma foto em JPEG ou PNG.");
    expect(() => checkProfilePhoto(0, "image/jpeg")).toThrow("A foto pode ter até 2 MB.");
    expect(() => checkProfilePhoto(2 * 1024 * 1024 + 1, "image/jpeg")).toThrow("A foto pode ter até 2 MB.");
  });

  it("o pedido só aceita remove booleano", () => {
    expect(normalizeProfilePhotoRequest(undefined)).toEqual({ remove: false });
    expect(normalizeProfilePhotoRequest({ remove: true })).toEqual({ remove: true });
    expect(() => normalizeProfilePhotoRequest({ remove: "sim" })).toThrow(ValidationError);
  });
});

describe("normalizeEmail", () => {
  it("tira espaços e deixa minúsculo", () => {
    expect(normalizeEmail("  Voce@Email.com ")).toBe("voce@email.com");
  });

  it.each(["rafa+jogo@gmail.com", "a.b_c@sub.dominio.com.br", "x@y.io"])("aceita %s", (value) => {
    expect(normalizeEmail(value)).toBe(value);
  });

  it.each([
    "",
    "   ",
    "capovill@g",
    "sem-arroba.com",
    "nome@dominio",
    "nome@dominio.c",
    "nome @dominio.com",
    ".nome@dominio.com",
    "nome.@dominio.com",
    "no..me@dominio.com",
    "nome@-dominio.com",
    "nome@dominio..com",
    "nome@dominio.c0m",
    `${"a".repeat(65)}@dominio.com`,
    `nome@${"a".repeat(250)}.com`,
    null,
    42,
  ])("recusa %s", (value) => {
    expect(() => normalizeEmail(value)).toThrow(ValidationError);
  });
});

describe("normalizeSessionName", () => {
  it("junta espaços repetidos", () => {
    expect(normalizeSessionName("  Pelada   de quinta ")).toBe("Pelada de quinta");
  });

  it("recusa nome vazio ou longo demais", () => {
    expect(() => normalizeSessionName("   ")).toThrow(ValidationError);
    expect(() => normalizeSessionName("a".repeat(51))).toThrow(ValidationError);
    expect(() => normalizeSessionName(42)).toThrow(ValidationError);
  });
});

describe("normalizeSessionLocation", () => {
  it("aceita vazio devolvendo null e junta espaços repetidos", () => {
    expect(normalizeSessionLocation("")).toBeNull();
    expect(normalizeSessionLocation("   ")).toBeNull();
    expect(normalizeSessionLocation(null)).toBeNull();
    expect(normalizeSessionLocation("  Arena   Society ")).toBe("Arena Society");
  });

  it("recusa local longo demais", () => {
    expect(() => normalizeSessionLocation("a".repeat(81))).toThrow(ValidationError);
    expect(() => normalizeSessionLocation(42)).toThrow(ValidationError);
  });
});

describe("normalizeProfileUpdate", () => {
  it("normaliza só os campos que vieram", () => {
    expect(normalizeProfileUpdate({ name: "  Laura   Suzuki " })).toEqual({ name: "Laura Suzuki" });
    expect(normalizeProfileUpdate({ username: " @Laura.S " })).toEqual({ username: "Laura.S" });
    expect(normalizeProfileUpdate({ name: "Laura", username: "laura_s", extra: 1 })).toEqual({
      name: "Laura",
      username: "laura_s",
    });
  });

  it("null conta como não mudar", () => {
    expect(normalizeProfileUpdate({ name: null, username: "laura" })).toEqual({ username: "laura" });
  });

  it.each([undefined, null, {}, { name: null }, "laura"])("recusa pedido sem nada (%s)", (value) => {
    expect(() => normalizeProfileUpdate(value)).toThrow("Informe o nome ou o nome de usuário.");
  });

  it("usa as mesmas mensagens do cadastro", () => {
    expect(() => normalizeProfileUpdate({ name: "   " })).toThrow("Informe seu nome.");
    expect(() => normalizeProfileUpdate({ username: "ra..fa" })).toThrow(
      "O ponto não pode ficar no começo, no fim ou repetido.",
    );
    const error = (() => {
      try {
        normalizeProfileUpdate({ name: "Laura", username: "a b" });
      } catch (e) {
        return e;
      }
    })();
    expect(error).toBeInstanceOf(ValidationError);
    expect((error as ValidationError).field).toBe("username");
  });
});

// A senha nova não passa por Function: quem confere no servidor é a política do Firebase Auth.
// Ela precisa dizer o mesmo que validateNewPassword do app (input_validation.dart).
describe("PASSWORD_POLICY", () => {
  it("exige 8 a 128 caracteres com maiúscula, minúscula e número, sem símbolo obrigatório", () => {
    expect(PASSWORD_POLICY.enforcementState).toBe("ENFORCE");
    expect(PASSWORD_POLICY.constraints).toEqual({
      requireUppercase: true,
      requireLowercase: true,
      requireNumeric: true,
      requireNonAlphanumeric: false,
      minLength: 8,
      maxLength: 128,
    });
  });

  it("não obriga quem tem senha antiga (6+) a trocar ao entrar", () => {
    expect(PASSWORD_POLICY.forceUpgradeOnSignin).toBe(false);
  });
});

describe("normalizeResetCode", () => {
  it("aceita 6 números, com espaços e zeros à esquerda", () => {
    expect(normalizeResetCode("123456")).toBe("123456");
    expect(normalizeResetCode(" 004 217 ")).toBe("004217");
  });

  it.each([undefined, null, 123456, "", "   "])("sem código: %s", (value) => {
    expect(() => normalizeResetCode(value)).toThrow("Digite o código que chegou no e-mail.");
  });

  it.each(["12345", "1234567", "12a456", "١٢٣٤٥٦"])("recusa %s", (value) => {
    expect(() => normalizeResetCode(value)).toThrow("O código tem 6 números.");
  });
});
