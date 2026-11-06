/* =====================================================================
   FBD 2026/27 — Grupo p1g7
   Sistema de Gestão Prisional — DDL (Microsoft SQL Server)
   Todas as tabelas ficam no schema "Prisao" para não chocar com as
   tabelas dos guiões das aulas práticas na BD p1g7.
   ===================================================================== */

-- ---------------------------------------------------------------------
-- 0. Schema + limpeza (permite correr o script várias vezes)
-- ---------------------------------------------------------------------
IF SCHEMA_ID('Prisao') IS NULL
    EXEC('CREATE SCHEMA Prisao');
GO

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
GO

-- ---------------------------------------------------------------------
-- 1. Pessoa e especialização (Método 1: uma tabela por subclasse)
-- ---------------------------------------------------------------------
CREATE TABLE Prisao.Pessoa (
    idPessoa        INT IDENTITY(1,1),
    NIF             CHAR(9)        NULL,          -- estrangeiros podem não ter NIF
    nome            NVARCHAR(100)  NOT NULL,
    dataNascimento  DATE           NOT NULL,
    rua             NVARCHAR(150)  NULL,          -- morada (atributo composto)
    codPostal       CHAR(8)        NULL,
    localidade      NVARCHAR(60)   NULL,
    -- idade é derivada de dataNascimento: não se guarda
    CONSTRAINT PK_Pessoa PRIMARY KEY (idPessoa),
    CONSTRAINT CK_Pessoa_NIF       CHECK (NIF LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'),
    CONSTRAINT CK_Pessoa_CodPostal CHECK (codPostal LIKE '[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9]'),
    CONSTRAINT CK_Pessoa_DataNasc  CHECK (dataNascimento <= CAST(GETDATE() AS DATE))
);
-- Chave candidata: NIF único quando existe (um UNIQUE normal só aceitaria um NULL)
CREATE UNIQUE INDEX UQ_Pessoa_NIF ON Prisao.Pessoa(NIF) WHERE NIF IS NOT NULL;

-- Atributo multivalorado "contacto"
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

-- ---------------------------------------------------------------------
-- 2. Bloco, Cela (entidade fraca) e Ocupação (histórico)
-- ---------------------------------------------------------------------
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
    numero      SMALLINT     NOT NULL,              -- chave parcial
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
    dataFim     DATE      NULL,                     -- NULL = ocupação atual
    CONSTRAINT PK_Ocupacao PRIMARY KEY (idPreso, dataInicio),
    CONSTRAINT FK_Ocupacao_Cela FOREIGN KEY (idBloco, numCela)
        REFERENCES Prisao.Cela(idBloco, numero),
    CONSTRAINT FK_Ocupacao_Preso FOREIGN KEY (idPreso)
        REFERENCES Prisao.Preso(idPessoa),
    CONSTRAINT CK_Ocupacao_Datas CHECK (dataFim IS NULL OR dataFim >= dataInicio)
);
-- Regra: cada preso tem no máximo UMA ocupação ativa
CREATE UNIQUE INDEX UQ_Ocupacao_Ativa ON Prisao.Ocupacao(idPreso) WHERE dataFim IS NULL;

-- ---------------------------------------------------------------------
-- 3. Crime, Condenação e relação N:M
-- ---------------------------------------------------------------------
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
    idPreso       INT            NOT NULL,          -- participação total em "tem"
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

-- ---------------------------------------------------------------------
-- 4. Autorizações e Visitas
-- ---------------------------------------------------------------------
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
    idPreso      INT           NOT NULL,            -- "recebe" (total)
    idVisitante  INT           NOT NULL,            -- "faz" (total)
    idGuarda     INT           NOT NULL,            -- "supervisiona" (total)
    CONSTRAINT PK_Visita PRIMARY KEY (idVisita),
    CONSTRAINT FK_Visita_Preso FOREIGN KEY (idPreso)
        REFERENCES Prisao.Preso(idPessoa),
    CONSTRAINT FK_Visita_Visitante FOREIGN KEY (idVisitante)
        REFERENCES Prisao.Visitante(idPessoa),
    CONSTRAINT FK_Visita_Guarda FOREIGN KEY (idGuarda)
        REFERENCES Prisao.Guarda(idPessoa),
    -- Regra: só visita quem está autorizado a visitar aquele preso
    CONSTRAINT FK_Visita_Autorizacao FOREIGN KEY (idPreso, idVisitante)
        REFERENCES Prisao.Autorizacao(idPreso, idVisitante),
    CONSTRAINT CK_Visita_Duracao CHECK (duracaoMin BETWEEN 1 AND 240),
    CONSTRAINT CK_Visita_Guarda  CHECK (idGuarda <> idVisitante)
);

-- ---------------------------------------------------------------------
-- 5. Turnos e destacamento (relação ternária Guarda–Bloco–Turno)
-- ---------------------------------------------------------------------
CREATE TABLE Prisao.Turno (
    idTurno     INT IDENTITY(1,1),
    data        DATE     NOT NULL,
    horaInicio  TIME(0)  NOT NULL,
    horaFim     TIME(0)  NOT NULL,                  -- se horaFim < horaInicio, o turno acaba no dia seguinte
    CONSTRAINT PK_Turno PRIMARY KEY (idTurno),
    CONSTRAINT UQ_Turno UNIQUE (data, horaInicio),
    CONSTRAINT CK_Turno_Horas CHECK (horaFim <> horaInicio)
);

CREATE TABLE Prisao.Destacamento (
    idTurno   INT NOT NULL,
    idGuarda  INT NOT NULL,
    idBloco   INT NOT NULL,
    -- PK sem idBloco: num turno, um guarda está num só bloco (cardinalidade 1 do lado do Bloco)
    CONSTRAINT PK_Destacamento PRIMARY KEY (idGuarda, idTurno),
    CONSTRAINT FK_Destacamento_Turno FOREIGN KEY (idTurno)
        REFERENCES Prisao.Turno(idTurno),
    CONSTRAINT FK_Destacamento_Guarda FOREIGN KEY (idGuarda)
        REFERENCES Prisao.Guarda(idPessoa),
    CONSTRAINT FK_Destacamento_Bloco FOREIGN KEY (idBloco)
        REFERENCES Prisao.Bloco(idBloco)
);
GO