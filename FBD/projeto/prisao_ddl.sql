/* =====================================================================
   FBD 2026/27 - Grupo p1g7
   Diogo Arede nº132465
   Afonso Costa nº132154
   
   Sistema de Gestão Prisional - DDL (Microsoft SQL Server)
   Todas as tabelas ficam no schema "Prisao" para não as perder no meio das
   tabelas das aulas.
   ===================================================================== */

SET XACT_ABORT ON;
SET NOCOUNT ON;

-- Selecionar a BD do grupo no SSMS. Este ficheiro não cria a base de dados.
-- Só mudar para 1 quando se pretende apagar e recriar TODAS as tabelas Prisao.
DECLARE @RecriarTabelas BIT = 0;
IF DB_NAME() IN (N'master', N'model', N'msdb', N'tempdb')
    THROW 51200, N'Selecione a base de dados do projeto antes de executar o DDL.', 1;
IF @RecriarTabelas = 0 AND EXISTS (
    SELECT 1 FROM sys.tables WHERE schema_id = SCHEMA_ID(N'Prisao')
)
    THROW 51201, N'Já existem tabelas Prisao. O DDL não foi executado. Consulte o README.', 1;

BEGIN TRY
BEGIN TRANSACTION;
IF SCHEMA_ID('Prisao') IS NULL
    EXEC('CREATE SCHEMA Prisao');

-- O DROP corre num lote próprio: o SQL Server recomenda separar DROP e
-- CREATE da mesma tabela em lotes diferentes. Continua na mesma transação.
EXEC(N'
DROP TABLE IF EXISTS Prisao.Destacamento;
DROP TABLE IF EXISTS Prisao.Turno;
DROP TABLE IF EXISTS Prisao.Visita;
DROP TABLE IF EXISTS Prisao.Autorizacao;
DROP TABLE IF EXISTS Prisao.Condenacao_Crime;
DROP TABLE IF EXISTS Prisao.Condenacao;
DROP TABLE IF EXISTS Prisao.Crime;
DROP TABLE IF EXISTS Prisao.Ocupacao;
DROP TABLE IF EXISTS Prisao.Cela;
DROP TABLE IF EXISTS Prisao.Bloco;
DROP TABLE IF EXISTS Prisao.Guarda;
DROP TABLE IF EXISTS Prisao.Funcionario;
DROP TABLE IF EXISTS Prisao.Visitante;
DROP TABLE IF EXISTS Prisao.Preso;
DROP TABLE IF EXISTS Prisao.Pessoa_Contacto;
DROP TABLE IF EXISTS Prisao.Pessoa;
');

CREATE TABLE Prisao.Pessoa (
    idPessoa        INT IDENTITY(1,1),
    NIF             CHAR(9)        NOT NULL,
    nome            NVARCHAR(100)  NOT NULL,
    dataNascimento  DATE           NOT NULL,
    rua             NVARCHAR(150)  NULL,
    codPostal       CHAR(8)        NULL,
    localidade      NVARCHAR(60)   NULL,

    CONSTRAINT PK_Pessoa PRIMARY KEY (idPessoa),
    CONSTRAINT UQ_Pessoa_NIF UNIQUE (NIF),
    CONSTRAINT CK_Pessoa_NIF       CHECK (NIF LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'),
    CONSTRAINT CK_Pessoa_CodPostal CHECK (codPostal LIKE '[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9]'),
    CONSTRAINT CK_Pessoa_DataNasc  CHECK (dataNascimento <= CAST(GETDATE() AS DATE))
);

-- Atributo multivalor "contacto"
CREATE TABLE Prisao.Pessoa_Contacto (
    idPessoa  INT          NOT NULL,
    contacto  VARCHAR(100) NOT NULL,
    CONSTRAINT PK_Pessoa_Contacto PRIMARY KEY (idPessoa, contacto),
    CONSTRAINT FK_Contacto_Pessoa FOREIGN KEY (idPessoa)
        REFERENCES Prisao.Pessoa(idPessoa) ON DELETE CASCADE
);

CREATE TABLE Prisao.Preso (
    idPessoa           INT          NOT NULL,
    numRecluso         VARCHAR(10)  NOT NULL,
    estado             VARCHAR(12)  NOT NULL,
    nivelPerigosidade  TINYINT      NOT NULL,
    CONSTRAINT PK_Preso PRIMARY KEY (idPessoa),
    CONSTRAINT UQ_Preso_NumRecluso UNIQUE (numRecluso),
    CONSTRAINT FK_Preso_Pessoa FOREIGN KEY (idPessoa)
        REFERENCES Prisao.Pessoa(idPessoa) ON DELETE CASCADE,
    CONSTRAINT CK_Preso_Estado CHECK (estado IN ('preventivo', 'condenado')),
    CONSTRAINT CK_Preso_Nivel  CHECK (nivelPerigosidade BETWEEN 1 AND 5)
);

CREATE TABLE Prisao.Visitante (
    idPessoa     INT  NOT NULL,
    dataRegisto  DATE NOT NULL CONSTRAINT DF_Visitante_DataRegisto DEFAULT (CAST(GETDATE() AS DATE)),
    CONSTRAINT PK_Visitante PRIMARY KEY (idPessoa),
    CONSTRAINT FK_Visitante_Pessoa FOREIGN KEY (idPessoa)
        REFERENCES Prisao.Pessoa(idPessoa) ON DELETE CASCADE
);

CREATE TABLE Prisao.Funcionario (
    idPessoa        INT           NOT NULL,
    numFuncionario  INT           NOT NULL,
    dataAdmissao    DATE          NOT NULL,
    cargo           NVARCHAR(50)  NOT NULL,
    CONSTRAINT PK_Funcionario PRIMARY KEY (idPessoa),
    CONSTRAINT UQ_Funcionario_Num UNIQUE (numFuncionario),
    CONSTRAINT FK_Funcionario_Pessoa FOREIGN KEY (idPessoa)
        REFERENCES Prisao.Pessoa(idPessoa) ON DELETE CASCADE
);

CREATE TABLE Prisao.Guarda (
    idPessoa  INT           NOT NULL,
    patente   NVARCHAR(30)  NOT NULL,
    CONSTRAINT PK_Guarda PRIMARY KEY (idPessoa),
    CONSTRAINT FK_Guarda_Funcionario FOREIGN KEY (idPessoa)
        REFERENCES Prisao.Funcionario(idPessoa) ON DELETE CASCADE
);


CREATE TABLE Prisao.Bloco (
    idBloco         INT IDENTITY(1,1),
    nome            NVARCHAR(30) NOT NULL,
    nivelSeguranca  VARCHAR(10)  NOT NULL,
    CONSTRAINT PK_Bloco PRIMARY KEY (idBloco),
    CONSTRAINT UQ_Bloco_Nome UNIQUE (nome),
    CONSTRAINT CK_Bloco_Nivel CHECK (nivelSeguranca IN ('minimo', 'medio', 'maximo'))
);

CREATE TABLE Prisao.Cela (
    idBloco     INT          NOT NULL,
    numero      SMALLINT     NOT NULL,
    capacidade  TINYINT      NOT NULL,
    tipo        VARCHAR(20)  NOT NULL,
    CONSTRAINT PK_Cela PRIMARY KEY (idBloco, numero),
    CONSTRAINT FK_Cela_Bloco FOREIGN KEY (idBloco)
        REFERENCES Prisao.Bloco(idBloco) ON DELETE CASCADE,
    CONSTRAINT CK_Cela_Numero     CHECK (numero > 0),
    CONSTRAINT CK_Cela_Capacidade CHECK (capacidade > 0),
    CONSTRAINT CK_Cela_Tipo       CHECK (tipo IN ('individual', 'partilhada', 'isolamento'))
);

CREATE TABLE Prisao.Ocupacao (
    idBloco     INT       NOT NULL,
    numCela     SMALLINT  NOT NULL,
    idPreso     INT       NOT NULL,
    dataInicio  DATE      NOT NULL,
    dataFim     DATE      NULL,
    CONSTRAINT PK_Ocupacao PRIMARY KEY (idPreso, dataInicio),
    CONSTRAINT FK_Ocupacao_Cela FOREIGN KEY (idBloco, numCela)
        REFERENCES Prisao.Cela(idBloco, numero),
    CONSTRAINT FK_Ocupacao_Preso FOREIGN KEY (idPreso)
        REFERENCES Prisao.Preso(idPessoa),
    CONSTRAINT CK_Ocupacao_Datas CHECK (dataFim IS NULL OR dataFim >= dataInicio),
    CONSTRAINT UQ_Ocupacao_Ativa UNIQUE (idPreso, dataFim)
);

CREATE TABLE Prisao.Crime (
    codCrime    VARCHAR(10)    NOT NULL,
    designacao  NVARCHAR(100)  NOT NULL,
    artigoCP    VARCHAR(20)    NULL,
    CONSTRAINT PK_Crime PRIMARY KEY (codCrime)
);

CREATE TABLE Prisao.Condenacao (
    idCondenacao  INT IDENTITY(1,1),
    numProcesso   VARCHAR(30)    NOT NULL,
    tribunal      NVARCHAR(100)  NOT NULL,
    dataSentenca  DATE           NOT NULL,
    penaMeses     SMALLINT       NOT NULL,
    idPreso       INT            NOT NULL,      
    CONSTRAINT PK_Condenacao PRIMARY KEY (idCondenacao),
    CONSTRAINT FK_Condenacao_Preso FOREIGN KEY (idPreso)
        REFERENCES Prisao.Preso(idPessoa),
    CONSTRAINT CK_Condenacao_Pena CHECK (penaMeses > 0)
);

CREATE TABLE Prisao.Condenacao_Crime (
    idCondenacao  INT          NOT NULL,
    codCrime      VARCHAR(10)  NOT NULL,
    CONSTRAINT PK_Condenacao_Crime PRIMARY KEY (idCondenacao, codCrime),
    CONSTRAINT FK_CC_Condenacao FOREIGN KEY (idCondenacao)
        REFERENCES Prisao.Condenacao(idCondenacao) ON DELETE CASCADE,
    CONSTRAINT FK_CC_Crime FOREIGN KEY (codCrime)
        REFERENCES Prisao.Crime(codCrime)
);


CREATE TABLE Prisao.Autorizacao (
    idPreso          INT          NOT NULL,
    idVisitante      INT          NOT NULL,
    grauParentesco   VARCHAR(30)  NOT NULL,
    dataAutorizacao  DATE         NOT NULL CONSTRAINT DF_Autorizacao_Data DEFAULT (CAST(GETDATE() AS DATE)),
    CONSTRAINT PK_Autorizacao PRIMARY KEY (idPreso, idVisitante),
    CONSTRAINT FK_Autorizacao_Preso FOREIGN KEY (idPreso)
        REFERENCES Prisao.Preso(idPessoa),
    CONSTRAINT FK_Autorizacao_Visitante FOREIGN KEY (idVisitante)
        REFERENCES Prisao.Visitante(idPessoa),
    CONSTRAINT CK_Autorizacao_Diferentes CHECK (idPreso <> idVisitante)
);

CREATE TABLE Prisao.Visita (
    idVisita     INT IDENTITY(1,1),
    dataHora     DATETIME2(0)  NOT NULL,
    duracaoMin   SMALLINT      NOT NULL,
    idPreso      INT           NOT NULL,
    idVisitante  INT           NOT NULL,         
    idGuarda     INT           NOT NULL,          
    CONSTRAINT PK_Visita PRIMARY KEY (idVisita),
    CONSTRAINT FK_Visita_Preso FOREIGN KEY (idPreso)
        REFERENCES Prisao.Preso(idPessoa),
    CONSTRAINT FK_Visita_Visitante FOREIGN KEY (idVisitante)
        REFERENCES Prisao.Visitante(idPessoa),
    CONSTRAINT FK_Visita_Guarda FOREIGN KEY (idGuarda)
        REFERENCES Prisao.Guarda(idPessoa),
    CONSTRAINT FK_Visita_Autorizacao FOREIGN KEY (idPreso, idVisitante)
        REFERENCES Prisao.Autorizacao(idPreso, idVisitante),
    CONSTRAINT CK_Visita_Duracao CHECK (duracaoMin BETWEEN 1 AND 240),
    CONSTRAINT CK_Visita_Guarda  CHECK (idGuarda <> idVisitante)
);

CREATE TABLE Prisao.Turno (
    idTurno     INT IDENTITY(1,1),
    data        DATE     NOT NULL,
    horaInicio  TIME(0)  NOT NULL,
    horaFim     TIME(0)  NOT NULL,
    CONSTRAINT PK_Turno PRIMARY KEY (idTurno),
    CONSTRAINT UQ_Turno UNIQUE (data, horaInicio),
    CONSTRAINT CK_Turno_Horas CHECK (horaFim <> horaInicio)
);

CREATE TABLE Prisao.Destacamento (
    idTurno   INT NOT NULL,
    idGuarda  INT NOT NULL,
    idBloco   INT NOT NULL,

    CONSTRAINT PK_Destacamento PRIMARY KEY (idGuarda, idTurno),
    CONSTRAINT FK_Destacamento_Turno FOREIGN KEY (idTurno)
        REFERENCES Prisao.Turno(idTurno),
    CONSTRAINT FK_Destacamento_Guarda FOREIGN KEY (idGuarda)
        REFERENCES Prisao.Guarda(idPessoa),
    CONSTRAINT FK_Destacamento_Bloco FOREIGN KEY (idBloco)
        REFERENCES Prisao.Bloco(idBloco)
);

-- Índices para o histórico por cela e as pesquisas mais frequentes.
-- As PKs e UNIQUE já criam os respetivos índices automaticamente.
CREATE INDEX IX_Ocupacao_Cela_Datas
    ON Prisao.Ocupacao (idBloco, numCela, dataInicio) INCLUDE (dataFim, idPreso);
CREATE INDEX IX_Visita_Preso_Data
    ON Prisao.Visita (idPreso, dataHora) INCLUDE (idVisitante, idGuarda, duracaoMin);
CREATE INDEX IX_Condenacao_Preso
    ON Prisao.Condenacao (idPreso) INCLUDE (penaMeses, dataSentenca);
CREATE INDEX IX_Destacamento_Turno
    ON Prisao.Destacamento (idTurno, idGuarda) INCLUDE (idBloco);

COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
