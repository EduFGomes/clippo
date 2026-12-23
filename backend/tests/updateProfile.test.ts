/**
 * Ponta a ponta do updateProfile (tela Perfil): troca de nome e @usuário, a trava do @ único
 * e as cópias do perfil em amizades (D16) e sessões (participantsPreview).
 *
 * Rode a partir de backend/tests com: npm run test:e2e
 */
import { beforeAll, describe, expect, it } from "vitest";

import { type Conta, chamar, criarConta, criarPessoa, fazerAmigos, ler, lerComoAdmin, texto } from "./e2e-helpers";

type Pessoa = Conta & { username: string };

let lia: Pessoa;
let max: Pessoa;
let noa: Pessoa;

const par = (a: Conta, b: Conta) => (a.uid < b.uid ? `${a.uid}_${b.uid}` : `${b.uid}_${a.uid}`);
const sufixo = () => `${Date.now() % 1_000_000}`;
const SESSAO = "e2e-perfil-sessao";

/** O nome/@ copiado na amizade para [quem]. */
async function copiaNaAmizade(a: Pessoa, b: Pessoa, quem: Pessoa) {
  const f = await ler(`friendships/${par(a, b)}`, a);
  const copia = f?.profiles?.mapValue?.fields?.[quem.uid]?.mapValue?.fields;
  return { name: texto(copia?.name), username: texto(copia?.username) };
}

/** Os nomes em participantsPreview, por uid. */
async function nomesNaSessao(conta: Conta) {
  const s = await ler(`sessions/${SESSAO}`, conta);
  const valores = (s?.participantsPreview?.arrayValue?.values ?? []) as any[];
  return Object.fromEntries(
    valores.map((v) => [texto(v.mapValue.fields.uid), texto(v.mapValue.fields.name)]),
  );
}

beforeAll(async () => {
  [lia, max, noa] = await Promise.all([
    criarPessoa("lia", "Lia Souza"),
    criarPessoa("max", "Max Prado"),
    criarPessoa("noa", "Noa Lima"),
  ]);
  await fazerAmigos(lia, max);
  // Pedido pendente: a cópia também precisa mudar.
  const pedido = await chamar("sendFriendRequest", noa, { username: lia.username });
  expect(pedido.status).toBe(200);
  const r = await chamar("saveSession", lia, {
    sessionId: SESSAO,
    name: "Pelada",
    startedAt: "2026-11-03T18:00:00.000Z",
    endedAt: "2026-11-03T19:00:00.000Z",
    participantIds: [max.uid],
    highlights: [],
  });
  expect(r.status).toBe(200);
}, 60_000);

describe("updateProfile", () => {
  it("muda o nome (normalizado) no perfil, na amizade, no pedido e na sessão", async () => {
    const r = await chamar("updateProfile", lia, { name: "  Lia   Souza Reis " });
    expect(r.status).toBe(200);
    expect(r.result).toEqual({ name: "Lia Souza Reis", username: lia.username });

    expect(texto((await ler(`users/${lia.uid}`, lia))?.name)).toBe("Lia Souza Reis");
    expect(await copiaNaAmizade(lia, max, lia)).toEqual({ name: "Lia Souza Reis", username: lia.username });
    expect((await copiaNaAmizade(lia, noa, lia)).name).toBe("Lia Souza Reis");
    const nomes = await nomesNaSessao(max);
    expect(nomes[lia.uid]).toBe("Lia Souza Reis");
    expect(nomes[max.uid]).toBe("Max Prado"); // a cópia do outro não muda
  });

  it("troca o @: libera o antigo, reserva o novo e atualiza a amizade", async () => {
    const antigo = lia.username;
    const novo = `lia.nova${sufixo()}`;
    const r = await chamar("updateProfile", lia, { username: ` @${novo} ` });
    expect(r.status).toBe(200);
    expect(r.result?.username).toBe(novo);
    lia = { ...lia, username: novo };

    expect(texto((await ler(`users/${lia.uid}`, lia))?.username)).toBe(novo);
    expect(texto((await ler(`usernames/${novo}`, max))?.uid)).toBe(lia.uid);
    expect(await lerComoAdmin(`usernames/${antigo}`)).toBeNull();
    expect((await copiaNaAmizade(lia, max, lia)).username).toBe(novo);

    // O @ antigo fica livre para outra pessoa e a amizade continua achando a Lia pelo novo.
    expect((await chamar("updateProfile", noa, { username: antigo })).status).toBe(200);
    expect(texto((await ler(`usernames/${antigo}`, lia))?.uid)).toBe(noa.uid);
  });

  it("recusa @ de outra pessoa sem mudar nada", async () => {
    const r = await chamar("updateProfile", lia, { name: "Outra Lia", username: max.username });
    expect(r.error?.message).toBe("Esse nome de usuário já está em uso.");
    expect(r.error?.details?.field).toBe("username");
    const perfil = await ler(`users/${lia.uid}`, lia);
    expect(texto(perfil?.name)).toBe("Lia Souza Reis");
    expect(texto(perfil?.username)).toBe(lia.username);
  });

  it("chamar de novo com o mesmo nome e @ não é erro", async () => {
    const r = await chamar("updateProfile", lia, { name: "Lia Souza Reis", username: lia.username });
    expect(r.status).toBe(200);
    expect(r.result).toEqual({ name: "Lia Souza Reis", username: lia.username });
    expect(texto((await ler(`usernames/${lia.username}`, lia))?.uid)).toBe(lia.uid);
  });

  it("valida como o cadastro, com o campo do erro", async () => {
    const nome = await chamar("updateProfile", lia, { name: "   " });
    expect(nome.error?.message).toBe("Informe seu nome.");
    expect(nome.error?.details?.field).toBe("name");
    const usuario = await chamar("updateProfile", lia, { username: "ra..fa" });
    expect(usuario.error?.message).toBe("O ponto não pode ficar no começo, no fim ou repetido.");
    expect(usuario.error?.details?.field).toBe("username");
    expect((await chamar("updateProfile", lia, {})).error?.message)
      .toBe("Informe o nome ou o nome de usuário.");
  });

  it("guarda as maiúsculas como a pessoa escreveu, com a trava em minúsculas", async () => {
    const minusculo = `max.caps${sufixo()}`;
    const comMaiusculas = minusculo.replace("max.caps", "Max.Caps");
    const antigo = max.username;
    const r = await chamar("updateProfile", max, { username: comMaiusculas });
    expect(r.result?.username).toBe(comMaiusculas);
    max = { ...max, username: comMaiusculas };

    expect(texto((await ler(`users/${max.uid}`, lia))?.username)).toBe(comMaiusculas);
    expect(texto((await ler(`usernames/${minusculo}`, lia))?.uid)).toBe(max.uid);
    expect(await lerComoAdmin(`usernames/${comMaiusculas}`)).toBeNull();
    expect(await lerComoAdmin(`usernames/${antigo}`)).toBeNull();
    expect((await copiaNaAmizade(lia, max, max)).username).toBe(comMaiusculas);
  });

  it('"Rafa" e "rafa" são o mesmo nome: outra pessoa não pega, nem editando nem criando conta', async () => {
    const outraCaixa = max.username.toUpperCase();
    const editando = await chamar("updateProfile", lia, { username: outraCaixa });
    expect(editando.error?.message).toBe("Esse nome de usuário já está em uso.");
    expect(editando.error?.details?.field).toBe("username");

    const nova = await criarConta("nova");
    const criando = await chamar("completeProfile", nova, {
      name: "Nova",
      username: outraCaixa,
      birthDate: "2000-01-01",
    });
    expect(criando.error?.message).toBe("Esse nome de usuário já está em uso.");
    expect(criando.error?.details?.field).toBe("username");
    expect(await lerComoAdmin(`users/${nova.uid}`)).toBeNull();
  });

  it("trocar só as maiúsculas do próprio @ funciona e não perde a trava", async () => {
    const trava = max.username.toLowerCase();
    for (const username of [trava, trava.toUpperCase()]) {
      const r = await chamar("updateProfile", max, { username });
      expect(r.result?.username).toBe(username);
      expect(texto((await ler(`users/${max.uid}`, max))?.username)).toBe(username);
      expect(texto((await lerComoAdmin(`usernames/${trava}`))?.uid)).toBe(max.uid);
      expect((await copiaNaAmizade(lia, max, max)).username).toBe(username);
      max = { ...max, username };
    }
  });

  it("trocar um @ com maiúsculas por outro libera o antigo", async () => {
    const travaAntiga = max.username.toLowerCase();
    const novo = `Max.Novo${sufixo()}`;
    expect((await chamar("updateProfile", max, { username: novo })).status).toBe(200);
    max = { ...max, username: novo };
    expect(await lerComoAdmin(`usernames/${travaAntiga}`)).toBeNull();
    expect(texto((await lerComoAdmin(`usernames/${novo.toLowerCase()}`))?.uid)).toBe(max.uid);
  });

  it("criar a conta com maiúsculas guarda como foi escrito, e repetir a chamada não é erro", async () => {
    const conta = await criarConta("caps");
    const username = `Caps.Lock${sufixo()}`;
    const pedido = { name: "Caps", username, birthDate: "2000-01-01" };
    expect((await chamar("completeProfile", conta, pedido)).result).toEqual({ username });
    expect((await chamar("completeProfile", conta, pedido)).result).toEqual({ username });
    // Repetido com outra caixa: é o mesmo @, e a resposta diz o que ficou guardado.
    const repetido = await chamar("completeProfile", conta, { ...pedido, username: username.toLowerCase() });
    expect(repetido.result).toEqual({ username });
    expect(texto((await ler(`users/${conta.uid}`, conta))?.username)).toBe(username);
    expect(texto((await lerComoAdmin(`usernames/${username.toLowerCase()}`))?.uid)).toBe(conta.uid);
  });

  it("sem login ou sem perfil, nada", async () => {
    expect((await chamar("updateProfile", null, { name: "X" })).error?.message)
      .toBe("Entre na sua conta para continuar.");
    const semPerfil = await criarConta("semperfil");
    expect((await chamar("updateProfile", semPerfil, { name: "X" })).error?.message)
      .toBe("Complete seu perfil antes de editar.");
  });
});
