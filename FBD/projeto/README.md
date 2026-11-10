## Grupo 7
### Diogo Arede nº132465
### Afonso Costas nº132154
##

### Alterações da v1 para a v2:

#### 1. Preso–Cela: de 1:N para N:M com histórico

Na v1: a relação ocupa era Cela 1 : N Preso, com um FK (idBloco, numCela) na tabela Preso. Só se sabia a cela atual de cada preso.

O problema era: perdia-se o histórico de transferências entre celas.

Na v2:

ocupa passa a N:M com os atributos dataInicio e dataFim.
O Preso perde o FK para a Cela.
Nova tabela Ocupacao(idBloco, numCela, idPreso, dataInicio, dataFim).
PK = (idPreso, dataInicio) e não (idPreso, idBloco, numCela). Com a segunda opção, um preso que voltasse à mesma cela daria chave duplicada.
dataFim = NULL representa a ocupação atual.

#### 2. Destacamento dos guardas: Turno passa a entidade (relação ternária)

Na v1: destacado em era uma relação N:M Guarda–Bloco com o atributo turno. Como um atributo de relação só guarda um valor por par (guarda, bloco), ficava apenas o turno mais recente.

O problema era: se houver um incidente (por exemplo, um motim), não dá para saber que guardas estavam de serviço nesse bloco a essa hora.

Na v2:

Nova entidade Turno (idTurno, data, horaInicio, horaFim).
destacado em passa a ser uma relação ternária Guarda–Bloco–Turno, com cardinalidades Guarda N, Turno M e Bloco 1 (num dado turno, um guarda está num só bloco).
Tabela Destacamento(idTurno, idGuarda, idBloco) com PK = (idGuarda, idTurno). Como o idBloco não faz parte da PK, a BD impede o mesmo guarda em dois blocos no mesmo turno.