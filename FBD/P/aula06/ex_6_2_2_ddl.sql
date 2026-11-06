
USE p1g7;
GO

CREATE SCHEMA GestStock;
GO

CREATE TABLE GestStock.Tipo_fornecedor (
    codigo      INT          NOT NULL,
    designacao  VARCHAR(50)  NOT NULL,
    PRIMARY KEY (codigo)
);

CREATE TABLE GestStock.Fornecedor (
    nif       INT           NOT NULL,
    nome      VARCHAR(100)  NOT NULL,
    fax       INT,
    endereco  VARCHAR(100),
    condpag   INT           CHECK (condpag >= 0),
    tipo      INT,
    PRIMARY KEY (nif),
    FOREIGN KEY (tipo) REFERENCES GestStock.Tipo_fornecedor(codigo)
);

CREATE TABLE GestStock.Produto (
    codigo    INT            NOT NULL,
    nome      VARCHAR(100)   NOT NULL,
    preco     DECIMAL(10,2)  NOT NULL CHECK (preco >= 0),
    iva       DECIMAL(4,2)   NOT NULL CHECK (iva >= 0),
    unidades  INT            NOT NULL DEFAULT 0 CHECK (unidades >= 0),
    PRIMARY KEY (codigo)
);

CREATE TABLE GestStock.Encomenda (
    numero      INT   NOT NULL,
    data        DATE  NOT NULL,
    fornecedor  INT   NOT NULL,
    PRIMARY KEY (numero),
    FOREIGN KEY (fornecedor) REFERENCES GestStock.Fornecedor(nif)
);

CREATE TABLE GestStock.Item (
    numEnc    INT  NOT NULL,
    codProd   INT  NOT NULL,
    unidades  INT  NOT NULL CHECK (unidades > 0),
    PRIMARY KEY (numEnc, codProd),
    FOREIGN KEY (numEnc)  REFERENCES GestStock.Encomenda(numero),
    FOREIGN KEY (codProd) REFERENCES GestStock.Produto(codigo)
);
GO