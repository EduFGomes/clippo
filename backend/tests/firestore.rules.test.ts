/**
 * Testes das regras do Firestore.
 *
 * Rode a partir de backend/tests com: npm test
 * (o comando sobe o Emulator, roda os testes e desliga o Emulator).
 *
 * Regra do time: toda mudança em firestore.rules vem com pelo menos um teste
 * de "pode" e um de "não pode".
 */
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { afterAll, beforeAll, beforeEach, describe, expect, it } from "vitest";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
  type RulesTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  collection,
  doc,
  getDoc,
  getDocs,
  orderBy,
  query,
  setDoc,
  where,
} from "firebase/firestore";

let env: RulesTestEnvironment;

beforeAll(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-clippo",
    firestore: {
      // npm test roda dentro de backend/tests, então as regras ficam uma pasta acima.
      rules: readFileSync(resolve(process.cwd(), "../firestore.rules"), "utf8"),
      host: "127.0.0.1",
      port: 8180,
    },
  });
});

afterAll(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  // Dados de exemplo gravados "por fora" das regras, como a Function faria.
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "users/alice"), { name: "Alice", username: "alice" });
    await setDoc(doc(db, "usernames/alice"), { uid: "alice" });
    await setDoc(doc(db, "userPrivate/alice"), { birthDate: "2001-02-28" });

    // alice e bob são amigos; carol pediu amizade à alice e ainda espera.
    await setDoc(doc(db, "friendships/alice_bob"), {
      uids: ["alice", "bob"],
      status: "accepted",
      requestedBy: "alice",
      requestedTo: "bob",
    });
    await setDoc(doc(db, "friendships/alice_carol"), {
      uids: ["alice", "carol"],
      status: "pending",
      requestedBy: "carol",
      requestedTo: "alice",
    });

    // carol pediu para trazer a sessão de quinta (da alice) para a de sábado (D18).
    await setDoc(doc(db, "sessionMergeRequests/sabado__quinta"), {
      uids: ["carol", "alice"],
      requestedBy: "carol",
      requestedTo: "alice",
    });

    // Sessão de quinta: alice (dona) e bob jogaram. A carol não.
    await setDoc(doc(db, "sessions/quinta"), {
      name: "Pelada de quinta",
      ownerId: "alice",
      participantIds: ["alice", "bob"],
      startedAt: new Date("2026-10-15T22:30:00Z"),
      highlightCount: 1,
    });
    await setDoc(doc(db, "sessions/quinta/highlights/lance1"), {
      title: "Lance 1",
      offsetSeconds: 760,
      durationSeconds: 30,
      status: "uploaded",
    });
    // Sessão de outra turma, para a consulta da Início ter o que NÃO devolver.
    await setDoc(doc(db, "sessions/sabado"), {
      name: "Vôlei de sábado",
      ownerId: "carol",
      participantIds: ["carol"],
      startedAt: new Date("2026-10-17T14:00:00Z"),
      highlightCount: 0,
    });
  });
});

describe("users/{uid} — perfil público", () => {
  it("usuário logado lê o perfil de outra pessoa", async () => {
    const db = env.authenticatedContext("bob").firestore();
    await assertSucceeds(getDoc(doc(db, "users/alice")));
  });

  it("visitante sem login não lê perfis", async () => {
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, "users/alice")));
  });

  it("nem o dono grava o próprio perfil pelo app (só a Function)", async () => {
    const db = env.authenticatedContext("alice").firestore();
    await assertFails(setDoc(doc(db, "users/alice"), { name: "Outro nome" }));
  });

  it("ninguém lista todos os perfis (um script não baixa a base inteira)", async () => {
    const db = env.authenticatedContext("bob").firestore();
    await assertFails(getDocs(collection(db, "users")));
    await assertFails(getDocs(query(collection(db, "users"), where("name", "==", "Alice"))));
  });
});

describe("usernames/{username} — trava do @", () => {
  it("usuário logado consulta se um @ existe", async () => {
    const db = env.authenticatedContext("bob").firestore();
    await assertSucceeds(getDoc(doc(db, "usernames/alice")));
  });

  it("ninguém lista todos os @ (a busca é por @ exato, D16)", async () => {
    const db = env.authenticatedContext("bob").firestore();
    await assertFails(getDocs(collection(db, "usernames")));
  });

  it("ninguém reserva um @ direto pelo app", async () => {
    const db = env.authenticatedContext("bob").firestore();
    await assertFails(setDoc(doc(db, "usernames/bob"), { uid: "bob" }));
  });
});

describe("userPrivate/{uid} — dados privados", () => {
  it("o dono lê os próprios dados privados", async () => {
    const db = env.authenticatedContext("alice").firestore();
    await assertSucceeds(getDoc(doc(db, "userPrivate/alice")));
  });

  it("outra pessoa logada NÃO lê a data de nascimento de ninguém", async () => {
    const db = env.authenticatedContext("bob").firestore();
    await assertFails(getDoc(doc(db, "userPrivate/alice")));
  });
});

describe("sessions/{sessionId} — a sessão só é vista por quem jogou (R11)", () => {
  it("participante lê a sessão", async () => {
    const db = env.authenticatedContext("bob").firestore();
    await assertSucceeds(getDoc(doc(db, "sessions/quinta")));
  });

  it("quem não participa NÃO lê a sessão", async () => {
    const db = env.authenticatedContext("carol").firestore();
    await assertFails(getDoc(doc(db, "sessions/quinta")));
  });

  it("visitante sem login não lê sessão", async () => {
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, "sessions/quinta")));
  });

  it("a consulta da Início devolve só as minhas sessões", async () => {
    const db = env.authenticatedContext("bob").firestore();
    const minhas = query(
      collection(db, "sessions"),
      where("participantIds", "array-contains", "bob"),
      orderBy("startedAt", "desc"),
    );
    const snap = await assertSucceeds(getDocs(minhas));
    expect(snap.docs.map((d) => d.id)).toEqual(["quinta"]);
  });

  it("listar sessions SEM filtrar por participantIds falha", async () => {
    // Por que: as regras valem documento por documento, então a consulta inteira
    // é recusada ao encontrar a sessão de sábado, que não é do bob.
    const db = env.authenticatedContext("bob").firestore();
    await assertFails(getDocs(collection(db, "sessions")));
  });

  it("ninguém grava sessão pelo app (só a Function grava, D15)", async () => {
    const db = env.authenticatedContext("alice").firestore();
    await assertFails(setDoc(doc(db, "sessions/nova"), {
      name: "Pelada de sexta",
      ownerId: "alice",
      participantIds: ["alice"],
    }));
  });
});

describe("sessions/{id}/highlights — a permissão vem da sessão", () => {
  it("participante lê os highlights da sessão", async () => {
    const db = env.authenticatedContext("bob").firestore();
    await assertSucceeds(getDoc(doc(db, "sessions/quinta/highlights/lance1")));
  });

  it("participante lista os highlights em ordem", async () => {
    const db = env.authenticatedContext("alice").firestore();
    const lances = query(
      collection(db, "sessions/quinta/highlights"),
      orderBy("offsetSeconds", "asc"),
    );
    await assertSucceeds(getDocs(lances));
  });

  it("quem não participa NÃO lê os highlights", async () => {
    const db = env.authenticatedContext("carol").firestore();
    await assertFails(getDoc(doc(db, "sessions/quinta/highlights/lance1")));
  });

  it("ninguém grava highlight pelo app (só a Function grava, D15)", async () => {
    const db = env.authenticatedContext("alice").firestore();
    await assertFails(
      setDoc(doc(db, "sessions/quinta/highlights/lance2"), { title: "Lance 2" }),
    );
  });
});

describe("friendships/{par} — só as duas pessoas veem a amizade (D16)", () => {
  it("cada um dos dois lê a amizade", async () => {
    await assertSucceeds(getDoc(doc(env.authenticatedContext("alice").firestore(), "friendships/alice_bob")));
    await assertSucceeds(getDoc(doc(env.authenticatedContext("bob").firestore(), "friendships/alice_bob")));
  });

  it("uma terceira pessoa NÃO lê a amizade dos outros", async () => {
    const db = env.authenticatedContext("carol").firestore();
    await assertFails(getDoc(doc(db, "friendships/alice_bob")));
  });

  it("a lista de amigos (uids contém eu, aceitas) devolve só as minhas", async () => {
    const db = env.authenticatedContext("alice").firestore();
    const amigos = query(
      collection(db, "friendships"),
      where("uids", "array-contains", "alice"),
      where("status", "==", "accepted"),
    );
    const snap = await assertSucceeds(getDocs(amigos));
    expect(snap.docs.map((d) => d.id)).toEqual(["alice_bob"]);
  });

  it("os pedidos recebidos aparecem para quem recebeu", async () => {
    const db = env.authenticatedContext("alice").firestore();
    const pedidos = query(
      collection(db, "friendships"),
      where("uids", "array-contains", "alice"),
      where("requestedTo", "==", "alice"),
      where("status", "==", "pending"),
    );
    const snap = await assertSucceeds(getDocs(pedidos));
    expect(snap.docs.map((d) => d.id)).toEqual(["alice_carol"]);
  });

  it("listar amizades SEM filtrar por uids falha", async () => {
    const db = env.authenticatedContext("alice").firestore();
    await assertFails(getDocs(collection(db, "friendships")));
  });

  it("ninguém aceita amizade gravando direto pelo app (só a Function)", async () => {
    const db = env.authenticatedContext("alice").firestore();
    await assertFails(setDoc(doc(db, "friendships/alice_carol"), {
      uids: ["alice", "carol"],
      status: "accepted",
    }));
    await assertFails(setDoc(doc(db, "friendships/alice_dave"), {
      uids: ["alice", "dave"],
      status: "accepted",
    }));
  });
});

describe("sessionMergeRequests — pedido para juntar sessões (D18)", () => {
  it("quem pediu e quem recebeu leem o pedido", async () => {
    await assertSucceeds(getDoc(doc(env.authenticatedContext("carol").firestore(), "sessionMergeRequests/sabado__quinta")));
    await assertSucceeds(getDoc(doc(env.authenticatedContext("alice").firestore(), "sessionMergeRequests/sabado__quinta")));
  });

  it("outra pessoa NÃO lê o pedido", async () => {
    const db = env.authenticatedContext("bob").firestore();
    await assertFails(getDoc(doc(db, "sessionMergeRequests/sabado__quinta")));
  });

  it("ninguém cria pedido direto pelo app (só a Function)", async () => {
    const db = env.authenticatedContext("alice").firestore();
    await assertFails(setDoc(doc(db, "sessionMergeRequests/quinta__sabado"), { uids: ["alice", "carol"] }));
  });
});

describe("posts — favoritos (R18–R22, D19)", () => {
  // alice favoritou um lance; bob é amigo dela; carol só pediu amizade (pending); dave não tem nada.
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, "posts/alice__quinta__lance1"), {
        ownerId: "alice",
        title: "Golaço",
        createdAt: new Date("2026-11-16T10:00:00Z"),
      });
      await setDoc(doc(db, "posts/carol__sabado__lance9"), {
        ownerId: "carol",
        title: "Saque",
        createdAt: new Date("2026-11-16T11:00:00Z"),
      });
      await setDoc(doc(db, "posts/alice__quinta__lance1/comments/c-000001"), { authorId: "bob", text: "Boa!" });
      await setDoc(doc(db, "posts/alice__quinta__lance1/likes/bob"), { uid: "bob" });
    });
  });

  it("quem favoritou e os amigos leem o favorito, as curtidas e os comentários", async () => {
    for (const uid of ["alice", "bob"]) {
      const db = env.authenticatedContext(uid).firestore();
      await assertSucceeds(getDoc(doc(db, "posts/alice__quinta__lance1")));
      await assertSucceeds(getDocs(collection(db, "posts/alice__quinta__lance1/comments")));
      await assertSucceeds(getDoc(doc(db, "posts/alice__quinta__lance1/likes/bob")));
    }
  });

  it("o amigo lista os favoritos do perfil com o filtro por ownerId", async () => {
    const db = env.authenticatedContext("bob").firestore();
    const snap = await assertSucceeds(
      getDocs(query(collection(db, "posts"), where("ownerId", "==", "alice"), orderBy("createdAt", "desc"))),
    );
    expect(snap.docs.map((d) => d.id)).toEqual(["alice__quinta__lance1"]);
  });

  it("quem NÃO é amigo (pedido pendente ou nenhum) não lê o favorito nem os comentários", async () => {
    for (const uid of ["carol", "dave"]) {
      const db = env.authenticatedContext(uid).firestore();
      await assertFails(getDoc(doc(db, "posts/alice__quinta__lance1")));
      await assertFails(getDocs(collection(db, "posts/alice__quinta__lance1/comments")));
      await assertFails(getDocs(query(collection(db, "posts"), where("ownerId", "==", "alice"))));
    }
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), "posts/alice__quinta__lance1")));
  });

  it("listar sem o filtro falha (bob não é amigo da carol)", async () => {
    const db = env.authenticatedContext("bob").firestore();
    await assertFails(getDocs(collection(db, "posts")));
  });

  it("ninguém favorita, curte ou comenta gravando direto pelo app (só Functions)", async () => {
    const db = env.authenticatedContext("alice").firestore();
    await assertFails(setDoc(doc(db, "posts/alice__quinta__lance2"), { ownerId: "alice" }));
    const bob = env.authenticatedContext("bob").firestore();
    await assertFails(setDoc(doc(bob, "posts/alice__quinta__lance1/likes/bob"), { uid: "bob" }));
    await assertFails(setDoc(doc(bob, "posts/alice__quinta__lance1/comments/c-000002"), { authorId: "bob", text: "Oi" }));
  });

  it("outra subcoleção do favorito continua bloqueada", async () => {
    const db = env.authenticatedContext("alice").firestore();
    await assertFails(getDoc(doc(db, "posts/alice__quinta__lance1/segredos/x")));
  });
});

describe("passwordResets (recuperação de senha)", () => {
  beforeEach(async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), "passwordResets/abc"), { codeHash: "x", attempts: 0 });
    });
  });

  it("a Function (que não passa pelas regras) lê e grava", async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      const ref = doc(ctx.firestore(), "passwordResets/abc");
      await assertSucceeds(setDoc(ref, { codeHash: "x", attempts: 1 }));
      await assertSucceeds(getDoc(ref));
    });
  });

  it("ninguém lê, lista nem grava pelo app, com ou sem login", async () => {
    for (const ctx of [env.unauthenticatedContext(), env.authenticatedContext("alice")]) {
      const db = ctx.firestore();
      await assertFails(getDoc(doc(db, "passwordResets/abc")));
      await assertFails(getDocs(collection(db, "passwordResets")));
      await assertFails(setDoc(doc(db, "passwordResets/abc"), { attempts: 0 }));
      await assertFails(setDoc(doc(db, "passwordResets/novo"), { attempts: 0 }));
    }
  });
});

describe("o resto continua bloqueado", () => {
  it("usuário logado não grava em coleções sem regra", async () => {
    const db = env.authenticatedContext("alice").firestore();
    await assertFails(setDoc(doc(db, "qualquerColecao/qualquer"), { a: 1 }));
  });

  it("usuário logado não lê coleções sem regra", async () => {
    const db = env.authenticatedContext("alice").firestore();
    await assertFails(getDoc(doc(db, "qualquerColecao/qualquer")));
  });
});
