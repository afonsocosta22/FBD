USE p1g7;
GO

CREATE SCHEMA Stocks;
GO

CREATE TABLE Stocks.Fornecedor (
    NIF                  CHAR(9)       NOT NULL,
    nome                 VARCHAR(100)  NOT NULL,
    endereco             VARCHAR(100),
    fax                  VARCHAR(15),
    condicoes_pagamento  VARCHAR(50),
    tipo                 VARCHAR(30),
    PRIMARY KEY (NIF)
);
GO

CREATE TABLE Stocks.Produto (
    codigo            INT           NOT NULL,
    nome              VARCHAR(100)  NOT NULL,
    preco             DECIMAL(10,2) NOT NULL CHECK (preco >= 0),
    taxa_iva          DECIMAL(4,2)  NOT NULL CHECK (taxa_iva >= 0),
    unidades_armazem  INT           NOT NULL DEFAULT 0 CHECK (unidades_armazem >= 0),
    PRIMARY KEY (codigo)
);
GO

CREATE TABLE Stocks.Encomenda (
    numero          INT       NOT NULL,
    data            DATE      NOT NULL,
    NIF_fornecedor  CHAR(9)   NOT NULL,
    PRIMARY KEY (numero),
    FOREIGN KEY (NIF_fornecedor) REFERENCES Stocks.Fornecedor(NIF)
);
GO

CREATE TABLE Stocks.Contem (
    num_encomenda   INT  NOT NULL,
    codigo_produto  INT  NOT NULL,
    unidades        INT  NOT NULL CHECK (unidades > 0),
    PRIMARY KEY (num_encomenda, codigo_produto),
    FOREIGN KEY (num_encomenda)  REFERENCES Stocks.Encomenda(numero),
    FOREIGN KEY (codigo_produto) REFERENCES Stocks.Produto(codigo)
);
GO