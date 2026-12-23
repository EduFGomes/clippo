/**
 * Domínio: usuários e conta.
 *
 * Pronto:
 * - completeProfile: chamada pelo app depois de criar a conta → cria o perfil e reserva o @usuário.
 * - updateProfile: tela Perfil → muda nome e/ou @usuário e atualiza as cópias em amizades e sessões.
 * - validateNewAccount: bloqueio do Auth → recusa a conta se o e-mail não for válido.
 * - deleteMyAccount: chamada pelo app → apaga a conta e os dados da pessoa (LGPD).
 * - requestPasswordReset: "Esqueci a senha" → manda um código de 6 números por e-mail (sem login).
 * - verifyPasswordResetCode: confere o código e libera a troca de senha no Firebase Auth (sem login).
 */
export { completeProfile } from "./completeProfile";
export { updateProfile } from "./updateProfile";
export { setProfilePhoto } from "./setProfilePhoto";
export { validateNewAccount } from "./validateNewAccount";
export { deleteMyAccount } from "./deleteMyAccount";
export { requestPasswordReset } from "./requestPasswordReset";
export { verifyPasswordResetCode } from "./verifyPasswordResetCode";
