# Regras de negócio

Cada regra tem um código curto, para ser citada em commits, testes e no diário.

## Contas e acesso

- **RN-US-01** Para usar o sistema é preciso entrar com e-mail e senha.
- **RN-US-02** Todo usuário tem nome, um e-mail válido, uma senha com pelo menos 6 caracteres e um cargo: administrador, gerente, técnico ou visualizador.
- **RN-US-03** Um e-mail só pode ter uma conta.
- **RN-US-04** A entrada vale por uma hora; depois é preciso entrar de novo.
- **RN-US-05** Um usuário inativo não entra.

## Equipamentos

- **RN-EQ-01** Cada pessoa vê, altera e exclui somente os equipamentos que ela mesma cadastrou.
- **RN-EQ-02** Somente administrador ou gerente cadastra e altera equipamentos.
- **RN-EQ-03** Todo equipamento tem nome, descrição, data de aquisição, número de patrimônio, status e categoria.
- **RN-EQ-04** O número de patrimônio é guardado no formato `PAT-...` e não se repete.
- **RN-EQ-05** O status de um equipamento é Ativo, Em Manutenção ou Inativo.
- **RN-EQ-06** A categoria escolhida precisa existir.
- **RN-EQ-07** Um equipamento que tem manutenções não pode ser excluído.
- **RN-EQ-08** A busca encontra o equipamento pelo nome ou pelo patrimônio, e pode ser filtrada por categoria e status.

## Manutenções

- **RN-MAN-01** Cada pessoa vê, altera e exclui somente as manutenções que ela mesma abriu.
- **RN-MAN-02** Somente administrador ou técnico abre e altera manutenções.
- **RN-MAN-03** Toda manutenção é de um equipamento que existe.
- **RN-MAN-04** A manutenção é Preventiva ou Corretiva.
- **RN-MAN-05** O status de uma manutenção é Pendente, Em Andamento ou Concluída.
- **RN-MAN-06** Uma manutenção Corretiva precisa descrever o problema.
- **RN-MAN-07** O custo não pode ser menor que o mínimo do tipo (hoje, zero).
- **RN-MAN-08** A data de conclusão não pode ser anterior à data de abertura.
- **RN-MAN-09** Uma manutenção concluída precisa ter a data de conclusão.
- **RN-MAN-10** Ao encerrar uma manutenção, ela passa a Concluída, o equipamento volta a Ativo, o responsável é avisado e o encerramento fica registrado no histórico.

## Onde cada regra está

| Regras | Código |
|---|---|
| RN-US-01 a 05 | `backend/app/auth.py`, `backend/app/usuarios/` |
| RN-EQ-02 e RN-MAN-02 | `backend/app/permissoes.py` |
| RN-EQ-01, 04, 06 e 07 | `backend/app/equipamentos/service.py` |
| RN-EQ-03 e 05, RN-MAN-04 e 05 | `schemas.py` de cada entidade |
| RN-EQ-08 | `backend/app/equipamentos/repository.py` |
| RN-MAN-01 e 03 | `backend/app/manutencoes/service.py` |
| RN-MAN-06 a 09 | `backend/app/manutencoes/regras.py` e `regras.json` |
| RN-MAN-10 | `backend/app/manutencoes/facade.py` e `backend/app/observer/` |
