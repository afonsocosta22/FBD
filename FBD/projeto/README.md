## Grupo 7
### Diogo Arede nº132465
### Afonso Costa nº132154
##

# Sistema de Gestão Prisional (FBD 2026/27)

Base de dados em **Microsoft SQL Server**, com tudo dentro do schema `Prisao` (na BD do grupo, `p1g7`), e uma aplicação em **C# / Windows Forms** que trabalha sobre ela.

## Ficheiros

| Ficheiro | O que tem |
|---|---|
| `SQL/prisao_ddl.sql` | Criação das 16 tabelas, com PK, FK, UNIQUE e CHECK |
| `SQL/prisao_indexes.sql` | 4 índices nas FKs mais pesquisadas |
| `SQL/prisao_insert.sql` | Dados fictícios de demonstração |
| `SQL/prisao_views.sql` | 7 views para as listagens da interface |
| `SQL/prisao_udfs.sql` | 2 UDFs: `fn_LugaresLivres` (escalar) e `fn_GuardasEmServico` (tabela) |
| `SQL/prisao_procedures.sql` | 13 stored procedures com as operações da aplicação |
| `SQL/prisao_triggers.sql` | 7 triggers para as regras da capacidade, das visitas, dos turnos e da especialização |
| `SQL/prisao_queries.sql` | 18 consultas de exemplo (as Q15 a Q18 também estão no separador **Consultas** da aplicação) |
| `SQL/prisao_testes.sql` | Testes manuais: o que tem de falhar e o que tem de funcionar |
| `Aplicacao_CSharp/` | Código da aplicação Windows Forms (ver o README dessa pasta) |
| `app/` | A aplicação já compilada (`GestaoPrisional.exe`) |
| `Relatorio_FBD_P1G7.pdf` | Relatório do projeto |
| `Video_app_GestaoPrisional.mp4` | Vídeo de demonstração da aplicação |
| `Sistema_Gestao_Prisional_DER.png` | Diagrama Entidade-Relação (versão 2) |
| `Sistema_Gestao_Prisional_ER.png` | Esquema relacional |
| `fase1/` | Entrega da primeira fase: análise de requisitos e diagrama da versão 1 (ver "Histórico do modelo") |

## Como instalar

Abrir cada ficheiro da pasta `SQL` no SSMS, com a BD `p1g7` selecionada, e correr por esta ordem:

1. `prisao_ddl.sql` (**apaga e recria as tabelas**, perdem-se os dados que lá estiverem)
2. `prisao_indexes.sql`
3. `prisao_insert.sql` (só uma vez, logo a seguir ao DDL)
4. `prisao_views.sql`
5. `prisao_udfs.sql`
6. `prisao_procedures.sql`
7. `prisao_triggers.sql` (depois das UDFs, porque o trigger da capacidade usa `fn_LugaresLivres`)
8. `prisao_queries.sql` e `prisao_testes.sql` para ver se está tudo bem

Views, UDFs, SPs e triggers usam `CREATE OR ALTER`, e o `prisao_indexes.sql` apaga cada índice antes de o criar, por isso podem ser corridos as vezes que quiserem.

**Se a `p1g7` já tem as tabelas e os dados**, não voltes a correr o DDL. Para atualizar as procedures (por exemplo, para ter a `AdicionarCela`), basta correr outra vez `prisao_procedures.sql`; para os triggers (por exemplo, o `TR_ValidarCapacidadeCela`), `prisao_triggers.sql`; para os índices, `prisao_indexes.sql`. Nenhum deles mexe nos dados.

## Correr a aplicação (para o professor)

1. Abrir `app/GestaoPrisional.exe` (precisa do .NET Framework 4.8, que já vem com o Windows 10/11).
2. Os dados de ligação à `p1g7` (servidor, utilizador e palavra-passe) estão num ficheiro `Ligacao.local.config`. Esse ficheiro vai no zip da entrega, mas não está no GitHub, porque tem a palavra-passe.
3. O servidor `192.168.182.10` só é acessível a partir da rede da UA ou da VPN da UA.
4. A aplicação liga à `p1g7` ao abrir e mostra a lista de presos. Se a ligação falhar, aparece a razão e o botão **Tentar ligar**.
5. Para correr a partir do código, abrir `Aplicacao_CSharp/GestaoPrisional.csproj` no Visual Studio e carregar em F5.

### Onde mudar o utilizador da base de dados

Basta alterar `User ID` e `Password` (e, se for outra BD, `Data Source` e `Initial Catalog`) na linha `connectionString` de:

- `app/Ligacao.local.config`, para o executável já compilado;
- `Aplicacao_CSharp/Ligacao.local.config`, para correr o projeto no Visual Studio (F5). Ao compilar, este ficheiro é copiado para junto do executável.

Não é preciso recompilar: a aplicação lê este ficheiro sempre que arranca. O código que o lê está no construtor de `Aplicacao_CSharp/BaseDados.cs`.

## Stored procedures

| Procedure | O que faz |
|---|---|
| `RegistarPreso` | Pessoa + Preso + primeira Ocupacao (+ contacto), numa transação |
| `TransferirPreso` | Fecha a ocupação atual e abre outra na cela de destino, numa transação |
| `RemoverPreso` | Apaga o preso e todo o seu histórico (visitas, autorizações, condenações, celas) |
| `RegistarVisitante` | Pessoa + Visitante (+ contacto) |
| `AutorizarVisitante` | Autoriza um visitante a visitar um preso |
| `RegistarVisita` | Regista uma visita (só se o visitante estiver autorizado) |
| `RegistarCondenacao` | Condenação + primeiro crime, e passa o preso a `condenado` |
| `AdicionarCrime` | Acrescenta um crime a uma condenação existente |
| `RegistarFuncionario` | Pessoa + Funcionario (ex.: Consultor) ou, com patente, também Guarda |
| `CriarTurno` | Cria um turno (data, hora de início e de fim) |
| `DestacarGuarda` | Põe um guarda num bloco num turno (relação ternária) |
| `AdicionarCela` | Cria uma cela num bloco existente, com número, capacidade e tipo |
| `AtualizarPessoa` | Altera nome e morada de qualquer pessoa |

## O que garante cada regra

| Regra | Como é garantida |
|---|---|
| NIF único e só com 9 dígitos | `UNIQUE` + `CHECK` |
| Um preso só tem uma cela atual | `UNIQUE (idPreso, dataFim)`: o SQL Server trata os NULL como iguais no UNIQUE, logo só pode haver um `dataFim = NULL` por preso |
| Uma cela não passa da capacidade | trigger `TR_CapacidadeCela` |
| Uma cela tem 1 ou 2 lugares | trigger `TR_ValidarCapacidadeCela` |
| Só visita quem está autorizado | FK composta `Visita (idPreso, idVisitante)` → `Autorizacao` |
| Visita não pode ser antes da autorização | trigger `TR_VisitaAposAutorizacao` |
| Num turno, um guarda só está num bloco | PK `Destacamento (idGuarda, idTurno)` |
| Um guarda não está em turnos sobrepostos | trigger `TR_TurnosSobrepostos` |
| Cada pessoa só tem um papel (Preso, Visitante ou Funcionário) | triggers `TR_DisjuntaPreso`, `TR_DisjuntaVisitante`, `TR_DisjuntaFuncionario` |
| Registar um preso não fica a meio | SP `RegistarPreso` com `BEGIN TRAN` + `TRY...CATCH` + `ROLLBACK` |

## Decisões

- **Especialização de Pessoa disjunta e total**: cada pessoa é Preso, Visitante ou Funcionário, só uma destas (não faz sentido um preso ser também visitante). O SQL Server não tem forma de dizer isto numa constraint, por isso há um trigger em cada subclasse. Guarda é subclasse de Funcionário (especialização parcial), logo um guarda é Funcionário + Guarda e isso é permitido.
- **Turnos** não passam da meia-noite (`CHECK horaFim > horaInicio`). Um turno da noite regista-se como 00:00–08:00 do dia seguinte. Assim a pergunta do motim é só `data = X AND hora entre horaInicio e horaFim`.
- **Ocupação**: `dataFim = NULL` é a cela atual. Numa transferência, a ocupação antiga fecha no dia anterior e a nova começa no dia da transferência (SP `TransferirPreso`).
- **Condenação com vários crimes**: `RegistarCondenacao` cria a condenação com o primeiro crime e `AdicionarCrime` acrescenta os outros.
- **Índices**: além dos que as PK e os UNIQUE já criam, há 4 índices nas FKs mais pesquisadas (`prisao_indexes.sql`, que explica cada um).
- Os erros nos triggers e SPs usam `RAISERROR` + `ROLLBACK TRAN`, como nos exemplos das aulas.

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
