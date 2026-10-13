USE p1g7;
GO

CREATE SCHEMA ATL;
GO

CREATE TABLE ATL.Pessoa (
    num_CC           VARCHAR(12)   NOT NULL,
    nome             VARCHAR(100)  NOT NULL,
    morada           VARCHAR(100),
    data_nascimento  DATE          NOT NULL,
    PRIMARY KEY (num_CC)
);
GO

CREATE TABLE ATL.Atividade (
    id_atividade  INT           NOT NULL,
    designacao    VARCHAR(50)   NOT NULL,
    custo         DECIMAL(6,2)  NOT NULL CHECK (custo >= 0),
    PRIMARY KEY (id_atividade)
);
GO

CREATE TABLE ATL.Professor (
    num_CC           VARCHAR(12)  NOT NULL,
    num_funcionario  INT          NOT NULL,
    telefone         VARCHAR(15),
    email            VARCHAR(50),
    PRIMARY KEY (num_CC),
    FOREIGN KEY (num_CC) REFERENCES ATL.Pessoa(num_CC),
    UNIQUE (num_funcionario)
);
GO

CREATE TABLE ATL.Encarregado (
    num_CC    VARCHAR(12)  NOT NULL,
    telefone  VARCHAR(15),
    email     VARCHAR(50),
    PRIMARY KEY (num_CC),
    FOREIGN KEY (num_CC) REFERENCES ATL.Pessoa(num_CC)
);
GO

CREATE TABLE ATL.PessoaAutorizada (
    num_CC    VARCHAR(12)  NOT NULL,
    telefone  VARCHAR(15),
    email     VARCHAR(50),
    PRIMARY KEY (num_CC),
    FOREIGN KEY (num_CC) REFERENCES ATL.Pessoa(num_CC)
);
GO

CREATE TABLE ATL.Turma (
    id_turma         INT          NOT NULL,
    ano_letivo       VARCHAR(9)   NOT NULL,
    designacao       VARCHAR(50)  NOT NULL,
    classe           TINYINT      NOT NULL CHECK (classe BETWEEN 0 AND 4),
    num_max_alunos   INT          NOT NULL CHECK (num_max_alunos > 0),
    num_CC_professor VARCHAR(12)  NOT NULL,   -- toda a turma tem professor
    PRIMARY KEY (id_turma),
    FOREIGN KEY (num_CC_professor) REFERENCES ATL.Professor(num_CC)
);
GO

CREATE TABLE ATL.Aluno (
    num_CC               VARCHAR(12)   NOT NULL,
    nome                 VARCHAR(100)  NOT NULL,
    morada               VARCHAR(100),
    data_nascimento      DATE          NOT NULL,
    id_turma             INT           NOT NULL,
    num_CC_encarregado   VARCHAR(12)   NOT NULL,
    relacao_encarregado  VARCHAR(30),
    PRIMARY KEY (num_CC),
    FOREIGN KEY (id_turma)           REFERENCES ATL.Turma(id_turma),
    FOREIGN KEY (num_CC_encarregado) REFERENCES ATL.Encarregado(num_CC)
);
GO

CREATE TABLE ATL.Disponibiliza (
    id_turma      INT  NOT NULL,
    id_atividade  INT  NOT NULL,
    PRIMARY KEY (id_turma, id_atividade),
    FOREIGN KEY (id_turma)     REFERENCES ATL.Turma(id_turma),
    FOREIGN KEY (id_atividade) REFERENCES ATL.Atividade(id_atividade)
);
GO

CREATE TABLE ATL.Frequenta (
    num_CC_aluno  VARCHAR(12)  NOT NULL,
    id_atividade  INT          NOT NULL,
    PRIMARY KEY (num_CC_aluno, id_atividade),
    FOREIGN KEY (num_CC_aluno) REFERENCES ATL.Aluno(num_CC),
    FOREIGN KEY (id_atividade) REFERENCES ATL.Atividade(id_atividade)
);
GO

CREATE TABLE ATL.AutorizadaLevantar (
    num_CC_aluno       VARCHAR(12)  NOT NULL,
    num_CC_autorizada  VARCHAR(12)  NOT NULL,
    relacao            VARCHAR(30),
    PRIMARY KEY (num_CC_aluno, num_CC_autorizada),
    FOREIGN KEY (num_CC_aluno)      REFERENCES ATL.Aluno(num_CC),
    FOREIGN KEY (num_CC_autorizada) REFERENCES ATL.PessoaAutorizada(num_CC)
);
GO