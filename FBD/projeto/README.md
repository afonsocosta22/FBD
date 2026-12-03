## Grupo 7
### Diogo Arede nº132465
### Afonso Costa nº132154
##

## Camada SQL

O projeto usa Microsoft SQL Server e o schema `Prisao`. A interface será escolhida pelo grupo numa fase seguinte.

| Ficheiro | Responsabilidade |
|---|---|
| `prisao_ddl.sql` | Criar as 16 tabelas, PKs, FKs, CHECKs, UNIQUEs e quatro índices de pesquisa. |
| `prisao_insert.sql` | Inserir os dados fictícios originais numa única transação. |
| `prisao_views.sql` | Criar oito consultas reutilizáveis como tabelas virtuais. |
| `prisao_procedures.sql` | Criar nove operações com parâmetros para a futura aplicação. |
| `prisao_triggers.sql` | Criar onze verificações automáticas de integridade. |
| `prisao_queries.sql` | Demonstrar 15 consultas/auditorias, apenas de leitura. |
| `prisao_tests.sql` | Testar operações válidas e erros esperados, com ROLLBACK por caso. |

`validar_sql.ps1` é uma ferramenta opcional para verificar a sintaxe sem ligar à BD. Usa o parser Microsoft ScriptDom e também analisa o SQL que está dentro dos casos de teste. Esta verificação não confirma execução, resultados, permissões nem concorrência.

### Como instalar numa base nova

Usar SQL Server 2016 SP1 ou posterior (`CREATE OR ALTER`). No SSMS, abrir uma query e **selecionar a base de dados de destino** na lista da barra superior. Os scripts não criam nem escolhem a base de dados automaticamente.

Executar os ficheiros completos, por esta ordem:

1. `prisao_ddl.sql`.
2. `prisao_views.sql`.
3. `prisao_triggers.sql`.
4. `prisao_procedures.sql`.
5. `prisao_insert.sql`.
6. `prisao_queries.sql` para consultar os resultados.

Parar se um ficheiro der erro; não continuar para o seguinte. Os triggers são instalados antes dos dados, para validar também os exemplos. Não selecionar apenas parte do DDL ou do INSERT: isso pode contornar as verificações iniciais e deixar uma transação aberta.

O DDL recusa executar se já existirem tabelas no schema. A variável `@RecriarTabelas = 1` permite uma reconstrução intencional: **apaga todos os dados de Prisao**. Depois é necessário reinstalar os triggers, que desaparecem quando as tabelas são eliminadas. Deixar o valor `0` no ficheiro normal.

O INSERT exige tabelas novas, com identidades nunca utilizadas, porque os dados originais usam IDs 1, 2, 3, etc. Não o voltar a executar numa BD já preenchida. Uma tentativa falhada pode consumir identidades, mesmo após ROLLBACK; para repetir a instalação de demonstração deve usar-se uma BD de teste nova ou uma reconstrução intencional da BD de teste.

### Se a p1g7 já tem os vossos dados

Não voltar a executar DDL nem INSERT. Instalar as views, executar Q14 e Q15 de `prisao_queries.sql` e rever eventuais resultados. Instalar depois os triggers e as procedures. `CREATE OR ALTER` permite atualizar estes objetos sem recriar as tabelas. Os quatro índices adicionais são criados nas instalações novas; as operações também funcionam sem eles numa instalação anterior.

Instalar um trigger não corrige nem valida automaticamente os dados antigos. Q14 identifica relações obrigatórias em falta; Q15 identifica violações das regras novas. Corrigir cada caso de acordo com os dados do grupo, sem apagar registos indiscriminadamente.

### O que faz cada objeto

**Views:** `vw_Presos`, `vw_OcupacoesAtuais`, `vw_LotacaoCelas`, `vw_CelasDisponiveis`, `vw_Visitas`, `vw_Turnos`, `vw_GuardasDestacados` e `vw_Condenacoes`.

Uma view guarda a definição de uma consulta. Por exemplo:

```sql
SELECT nomeBloco, numCela, lugaresLivres
FROM Prisao.vw_CelasDisponiveis
ORDER BY nomeBloco, numCela;
```

`vw_Condenacoes` tem uma linha por crime. Uma condenação com dois crimes aparece duas vezes; para somar penas ou contar condenações, usar `Prisao.Condenacao`, como em Q13. A soma de penas é apenas uma estatística e não calcula uma data de libertação.

**Procedures:** operações chamadas explicitamente com `EXEC`.

| Procedure | Resultado |
|---|---|
| `RegistarPreso` | Cria Pessoa, Preso, ocupação inicial e contacto opcional numa transação. |
| `TransferirPreso` | Fecha a ocupação atual e abre outra, preservando o histórico. |
| `RegistarVisitante` | Cria Pessoa, Visitante e contacto opcional. |
| `AutorizarVisitante` | Associa um visitante a um preso, com relação e data de autorização. |
| `RegistarVisita` | Regista uma visita, com autorização válida e guarda existente. |
| `RegistarCondenacao` | Cria a condenação com um ou vários crimes e passa o preso a condenado. |
| `DestacarGuarda` | Atribui um guarda a um bloco num turno existente. |
| `AtualizarDadosPessoa` | Substitui os dados pessoais; NULL limpa os campos opcionais. |
| `ConsultarPreso` | Pesquisa pelo número de recluso e apresenta também a cela atual. |

As procedures de criação devolvem o novo ID através de um parâmetro `OUTPUT`. `RegistarCondenacao` recebe os códigos dos crimes numa tabela do tipo `Prisao.ListaCrimes`.

Exemplo de leitura:

```sql
EXEC Prisao.ConsultarPreso @numRecluso = 'R001';
```

Exemplo de transferência **apenas para experimentar na BD de teste**, sem guardar a alteração:

```sql
DECLARE @preso INT = (SELECT idPessoa FROM Prisao.Preso WHERE numRecluso = 'R002');
DECLARE @bloco INT = (SELECT idBloco FROM Prisao.Bloco WHERE nome = N'Bloco A');
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC Prisao.TransferirPreso @preso, @bloco, 2, '20261110';
    EXEC Prisao.ConsultarPreso 'R002';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
```

Exemplo de preparação do parâmetro com vários crimes (não executa a condenação):

```sql
DECLARE @crimes Prisao.ListaCrimes;
INSERT INTO @crimes (codCrime) VALUES ('CR01'), ('CR02');
-- Passar @crimes a Prisao.RegistarCondenacao, com os restantes parâmetros.
-- Existe um exemplo completo e reversível em prisao_tests.sql.
```

**Triggers:** executam automaticamente quando um INSERT, UPDATE ou DELETE altera a tabela respetiva.

| Trigger | Proteção |
|---|---|
| `TR_OcupacaoSobreposta` | Impede intervalos sobrepostos para o mesmo preso e ocupações futuras. |
| `TR_CapacidadeCela` | Impede exceder a capacidade, incluindo no histórico. |
| `TR_AlterarCapacidadeCela` | Impede uma redução de capacidade que invalide ocupações registadas. |
| `TR_EspecializacaoPreso` | Impede que um Preso também seja Visitante ou Funcionário. |
| `TR_EspecializacaoVisitante` | Impede que um Visitante também seja Preso ou Funcionário. |
| `TR_EspecializacaoFuncionario` | Impede que um Funcionário também seja Preso ou Visitante. |
| `TR_DataAutorizacao` | Impede visitas anteriores à autorização. |
| `TR_AlterarDataAutorizacao` | Impede que uma alteração da autorização invalide visitas existentes. |
| `TR_ValidarDestacamentos` | Impede destacar o mesmo guarda em turnos sobrepostos. |
| `TR_ValidarTurnos` | Verifica novamente os destacamentos quando o horário de um turno muda. |
| `TR_CondenacaoManterCrime` | Impede remover o último crime de uma condenação existente. |

Os triggers verificam conjuntos de linhas, não apenas uma linha de `inserted`/`deleted`. As leituras relevantes usam `UPDLOCK, HOLDLOCK`. Sob concorrência pode ocorrer um deadlock: a futura aplicação deve repetir a transação completa após o erro 1205. Os testes incluídos são sequenciais; um teste real com duas sessões SQL em simultâneo continua necessário antes de afirmar validação de concorrência. Referências: [triggers com várias linhas](https://learn.microsoft.com/en-us/sql/relational-databases/triggers/create-dml-triggers-to-handle-multiple-rows-of-data) e [bloqueios e transações](https://learn.microsoft.com/en-us/sql/relational-databases/sql-server-transaction-locking-and-row-versioning-guide).

### Regras e limites assumidos

- Pessoa tem papéis disjuntos: Preso, Visitante ou Funcionário. Esta decisão foi confirmada pelo grupo. Guarda é um subtipo de Funcionário, pelo que a associação Funcionário + Guarda é correta.
- As ocupações usam `DATE` e intervalos inclusivos: `dataFim` é o último dia na cela. A nova cela começa no dia seguinte. A chave atual não permite duas entradas do mesmo preso no mesmo dia; para representar transferências à hora seria preciso alterar o modelo.
- `dataFim = NULL` representa a ocupação atual. Datas de início ou de fim futuras não são aceites: este modelo regista ocupações efetivas, não reservas futuras.
- A capacidade atual da cela é aplicada a todo o histórico, pois o modelo não guarda um histórico de capacidades. Uma redução não pode invalidar uma ocupação passada. Se o grupo quiser alterações de capacidade ao longo do tempo, precisa de modelar essa informação.
- Turnos usam intervalos `[inicio, fim)`: um que acaba às 16h é compatível com outro que começa às 16h. Se `horaFim < horaInicio`, o fim ocorre no dia seguinte.
- O UNIQUE original `(idPreso, dataFim)` já impede duas ocupações com NULL para o mesmo preso no SQL Server. O trigger acrescenta a validação de sobreposições no histórico.
- As FKs garantem existência de pessoas, celas, autorizações e guardas. Não repetimos essas regras com triggers. A validação da autorização considera a data, não uma hora, porque o atributo é `DATE`.
- O modelo não define exclusividade de supervisão de visitas, nem exige que o guarda supervisor esteja destacado no bloco do preso. Essas regras não foram inventadas. Também não calcula progressões de pena, libertações ou regras jurídicas reais.
- A participação obrigatória de Preso em Ocupacao e de Condenacao em Condenacao_Crime é garantida **pelas procedures de registo**. O SQL Server não tem constraints diferidas para inserir pai e filho em comandos separados. Quem escreve diretamente nas tabelas pode criar um registo incompleto; Q14 deteta isso. A interface deve usar as procedures para estas operações. O trigger adicional impede retirar o último crime, mas não impede inserir manualmente uma condenação vazia.
- Em erro, as procedures compostas fazem ROLLBACK da transação inteira, incluindo uma transação aberta pelo chamador. Em sucesso, respeitam a transação exterior, que continua por confirmar. A futura interface deve apresentar o erro e não continuar a operação parcialmente.

### Como testar e o que foi verificado

Preparar uma base dedicada, por exemplo `p1g7_Teste`, usando a conta e as permissões disponíveis no SQL Server. A criação da base deve ser feita separadamente da p1g7. Nessa base, executar a sequência de instalação e depois `prisao_tests.sql`.

O ficheiro de testes recusa uma base cujo nome não termine em `_Teste`. Mostra uma linha por caso, com o erro esperado e o obtido. Um teste que esperava o erro 51002 não passa se receber outro erro. No final, qualquer falha produz o erro 51998. Cada teste faz ROLLBACK, mas os contadores IDENTITY podem avançar.

Cobertura: chaves e CHECKs; lotação atual e histórica; especialização disjunta; autorizações; turnos adjacentes e noturnos; atualizações; inserções com várias linhas; operações compostas e rollback; condenações com vários crimes; eliminação em cascata e pesquisas.

Validação offline:

```powershell
.\validar_sql.ps1
```

Estado da preparação: a sintaxe é verificada localmente com ScriptDom. **A execução dos testes no motor SQL Server ainda está pendente.** O parser não substitui essa execução. Não foram aplicadas alterações à base de dados do grupo.

### Próximos passos do grupo

1. Executar os testes na BD de teste e guardar os resultados para o relatório.
2. Alinhar a análise de requisitos em PDF com a versão atual: Ocupacao, Turno e a especialização disjunta. O PDF ainda descreve o modelo anterior; este trabalho não o substituiu.
3. Rever em conjunto as regras e conseguir explicar uma consulta, uma procedure e um trigger.
4. Escolher a interface. Na aplicação, enviar parâmetros para as procedures e usar as views nas listagens.

## Histórico do modelo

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
