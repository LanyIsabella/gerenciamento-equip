final _formatoEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validarNome(String? valor) {
  if (valor == null || valor.trim().isEmpty) return 'Informe o seu nome.';
  return null;
}

String? validarEmail(String? valor) {
  if (valor == null || !_formatoEmail.hasMatch(valor.trim())) {
    return 'Informe um e-mail válido.';
  }
  return null;
}

String? validarSenhaInformada(String? valor) {
  if (valor == null || valor.isEmpty) return 'Informe a senha.';
  return null;
}

String? validarSenhaNova(String? valor) {
  if (valor == null || valor.trim().length < 6) {
    return 'A senha precisa de pelo menos 6 caracteres.';
  }
  return null;
}
