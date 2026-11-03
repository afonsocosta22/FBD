CREATE SCHEMA Gym;
GO

CREATE TABLE Gym.Socio(
    ns VARCHAR(50) NOT NULL PRIMARY KEY,
    nome VARCHAR(50) NOT NULL,
    dataNasc DATE NOT NULL
);
GO

CREATE TABLE Gym.Contacto_Socio(
    telefone CHAR(9) NOT NULL,
    ns_socio VARCHAR(50) NOT NULL,

    PRIMARY KEY(telefone, ns_socio),

    FOREIGN KEY(ns_socio)
        REFERENCES Gym.Socio(ns)
);
GO

CREATE TABLE Gym.Premium(
    ns_socio VARCHAR(50) NOT NULL PRIMARY KEY,
    desconto INT CHECK (desconto > 0 AND desconto < 101),
    
    FOREIGN KEY(ns_socio)
        REFERENCES Gym.Socio(ns)
);
GO

CREATE TABLE Gym.Normal(
    ns_socio VARCHAR(50) NOT NULL PRIMARY KEY,

    FOREIGN KEY(ns_socio)
        REFERENCES Gym.Socio(ns)
);
GO

CREATE TABLE Gym.Instrutor(
    NIF CHAR(9) NOT NULL PRIMARY KEY,
    nome_ins VARCHAR(50) NOT NULL,
    esp VARCHAR(20),
);
GO

CREATE TABLE Gym.Aula(
    cod VARCAHR(50) NOT NULL PRIMARY KEY,
    nome_aula VARCHAR(50) NOT NULL,
    sala VARCHAR(10) NOT NULL,
    NIF_ins CHAR(9) NOT NULL,

    FOREIGN KEY(NIF_ins)
        REFERENCES Gym.Instrutor(NIF)
);
GO

CREATE TABLE Gym.Sessao(
    n VARCHAR(10) NOT NULL,
    cod_aula VARCHAR(50) NOT NULL,
    marcacao DATETIME NOT NULL,

    PRIMARY KEY(n, cod_aula),

    FOREIGN KEY(cod_aula)
        REFERENCES Gym.Aula(cod)
);
GO

CREATE TABLE Gym.Inscrever(
    ns_socio VARCHAR(50) NOT NULL,
    cod_aula VARCHAR(50) NOT NULL,
    data_insc DATE DEFAULT GETDATE(),

    FOREIGN KEY(ns_socio)
        REFERENCES Gym.Socio(ns),

    FOREIGN KEY(cod_aula)
        REFERENCES Gym.Aula(cod)
);
GO

