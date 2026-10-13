USE p1g7;
GO

CREATE SCHEMA Conferencia;
GO

CREATE TABLE Conferencia.Instituicao (
    nome      VARCHAR(100)  NOT NULL,
    endereco  VARCHAR(100),
    PRIMARY KEY (nome)
);
GO

CREATE TABLE Conferencia.Conferencia (
    id_conferencia  INT  NOT NULL,
    PRIMARY KEY (id_conferencia)
);
GO

CREATE TABLE Conferencia.Pessoa (
    email            VARCHAR(50)   NOT NULL,
    nome             VARCHAR(100)  NOT NULL,
    nome_instituicao VARCHAR(100)  NOT NULL,
    PRIMARY KEY (email),
    FOREIGN KEY (nome_instituicao) REFERENCES Conferencia.Instituicao(nome)
);
GO

CREATE TABLE Conferencia.Autor (
    email  VARCHAR(50)  NOT NULL,
    PRIMARY KEY (email),
    FOREIGN KEY (email) REFERENCES Conferencia.Pessoa(email)
);
GO

CREATE TABLE Conferencia.Participante (
    email           VARCHAR(50)   NOT NULL,
    data_inscricao  DATE          NOT NULL,
    morada          VARCHAR(100),
    id_conferencia  INT           NOT NULL,
    PRIMARY KEY (email),
    FOREIGN KEY (email) REFERENCES Conferencia.Pessoa(email),
    FOREIGN KEY (id_conferencia) REFERENCES Conferencia.Conferencia(id_conferencia)
);
GO

CREATE TABLE Conferencia.Estudante (
    email                     VARCHAR(50)   NOT NULL,
    localizacao_comprovativo  VARCHAR(200),
    PRIMARY KEY (email),
    FOREIGN KEY (email) REFERENCES Conferencia.Participante(email)
);
GO

CREATE TABLE Conferencia.NaoEstudante (
    email                   VARCHAR(50)  NOT NULL,
    ref_transacao_bancaria  VARCHAR(50),
    PRIMARY KEY (email),
    FOREIGN KEY (email) REFERENCES Conferencia.Participante(email)
);
GO

CREATE TABLE Conferencia.Artigo (
    num_registo     INT           NOT NULL,
    titulo          VARCHAR(200)  NOT NULL,
    id_conferencia  INT           NOT NULL,
    PRIMARY KEY (num_registo),
    FOREIGN KEY (id_conferencia) REFERENCES Conferencia.Conferencia(id_conferencia)
);
GO

CREATE TABLE Conferencia.Escreve (
    email_autor         VARCHAR(50)  NOT NULL,
    num_registo_artigo  INT          NOT NULL,
    PRIMARY KEY (email_autor, num_registo_artigo),
    FOREIGN KEY (email_autor) REFERENCES Conferencia.Autor(email),
    FOREIGN KEY (num_registo_artigo) REFERENCES Conferencia.Artigo(num_registo)
);
GO