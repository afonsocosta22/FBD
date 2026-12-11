/* Stored Procedures: as operações que a interface vai chamar com EXEC.
   Correr depois do DDL e das views.

   As SPs que mexem em várias tabelas usam uma transação com TRY...CATCH:
   se alguma coisa falhar, faz-se ROLLBACK e não fica nada a meio
   (ex.: uma Pessoa criada sem o Preso correspondente). */

-- Regista um preso novo: Pessoa + Preso + primeira Ocupacao (+ contacto, se houver)
CREATE OR ALTER PROCEDURE Prisao.RegistarPreso
    @NIF CHAR(9),
    @nome NVARCHAR(100),
    @dataNascimento DATE,
    @numRecluso VARCHAR(10),
    @estado VARCHAR(12),
    @nivelPerigosidade TINYINT,
    @idBloco INT,
    @numCela SMALLINT,
    @dataEntrada DATE,
    @rua NVARCHAR(150) = NULL,
    @codPostal CHAR(8) = NULL,
    @localidade NVARCHAR(60) = NULL,
    @contacto VARCHAR(100) = NULL,
    @idPreso INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;

        INSERT INTO Prisao.Pessoa (NIF, nome, dataNascimento, rua, codPostal, localidade)
        VALUES (@NIF, @nome, @dataNascimento, @rua, @codPostal, @localidade);

        SET @idPreso = SCOPE_IDENTITY();   -- id gerado pelo IDENTITY da Pessoa

        INSERT INTO Prisao.Preso (idPessoa, numRecluso, estado, nivelPerigosidade)
        VALUES (@idPreso, @numRecluso, @estado, @nivelPerigosidade);

        INSERT INTO Prisao.Ocupacao (idBloco, numCela, idPreso, dataInicio, dataFim)
        VALUES (@idBloco, @numCela, @idPreso, @dataEntrada, NULL);

        IF @contacto IS NOT NULL
            INSERT INTO Prisao.Pessoa_Contacto (idPessoa, contacto)
            VALUES (@idPreso, @contacto);

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        SET @idPreso = NULL;
        DECLARE @msg NVARCHAR(2048) = ERROR_MESSAGE();
        RAISERROR (@msg, 16, 1);
    END CATCH
END;
GO

-- Muda um preso de cela: fecha a ocupação atual (dataFim = dia anterior)
-- e abre uma nova na cela de destino. O trigger de capacidade valida a cela nova.
CREATE OR ALTER PROCEDURE Prisao.TransferirPreso
    @idPreso INT,
    @idBlocoDestino INT,
    @numCelaDestino SMALLINT,
    @dataTransferencia DATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Prisao.Ocupacao WHERE idPreso = @idPreso AND dataFim IS NULL)
    BEGIN
        RAISERROR ('Este preso não tem nenhuma cela atual.', 16, 1);
        RETURN;
    END

    BEGIN TRY
        BEGIN TRAN;

        UPDATE Prisao.Ocupacao
        SET dataFim = DATEADD(DAY, -1, @dataTransferencia)
        WHERE idPreso = @idPreso AND dataFim IS NULL;

        INSERT INTO Prisao.Ocupacao (idBloco, numCela, idPreso, dataInicio, dataFim)
        VALUES (@idBlocoDestino, @numCelaDestino, @idPreso, @dataTransferencia, NULL);

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        DECLARE @msg NVARCHAR(2048) = ERROR_MESSAGE();
        RAISERROR (@msg, 16, 1);
    END CATCH
END;
GO

-- Regista um visitante novo: Pessoa + Visitante (+ contacto)
CREATE OR ALTER PROCEDURE Prisao.RegistarVisitante
    @NIF CHAR(9),
    @nome NVARCHAR(100),
    @dataNascimento DATE,
    @rua NVARCHAR(150) = NULL,
    @codPostal CHAR(8) = NULL,
    @localidade NVARCHAR(60) = NULL,
    @contacto VARCHAR(100) = NULL,
    @idVisitante INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;

        INSERT INTO Prisao.Pessoa (NIF, nome, dataNascimento, rua, codPostal, localidade)
        VALUES (@NIF, @nome, @dataNascimento, @rua, @codPostal, @localidade);

        SET @idVisitante = SCOPE_IDENTITY();

        INSERT INTO Prisao.Visitante (idPessoa) VALUES (@idVisitante);  -- dataRegisto = hoje (DEFAULT)

        IF @contacto IS NOT NULL
            INSERT INTO Prisao.Pessoa_Contacto (idPessoa, contacto)
            VALUES (@idVisitante, @contacto);

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        SET @idVisitante = NULL;
        DECLARE @msg NVARCHAR(2048) = ERROR_MESSAGE();
        RAISERROR (@msg, 16, 1);
    END CATCH
END;
GO

-- Autoriza um visitante a visitar um preso
CREATE OR ALTER PROCEDURE Prisao.AutorizarVisitante
    @idPreso INT,
    @idVisitante INT,
    @grauParentesco VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Prisao.Autorizacao (idPreso, idVisitante, grauParentesco)
    VALUES (@idPreso, @idVisitante, @grauParentesco);   -- dataAutorizacao = hoje (DEFAULT)
END;
GO

-- Regista uma visita (a FK para Autorizacao garante que o visitante está autorizado)
CREATE OR ALTER PROCEDURE Prisao.RegistarVisita
    @idPreso INT,
    @idVisitante INT,
    @idGuarda INT,
    @dataHora DATETIME2(0),
    @duracaoMin SMALLINT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Prisao.Visita (dataHora, duracaoMin, idPreso, idVisitante, idGuarda)
    VALUES (@dataHora, @duracaoMin, @idPreso, @idVisitante, @idGuarda);
END;
GO

-- Regista uma condenação com o primeiro crime e passa o preso a 'condenado'.
-- Se a condenação tiver mais crimes, usar a seguir Prisao.AdicionarCrime.
CREATE OR ALTER PROCEDURE Prisao.RegistarCondenacao
    @idPreso INT,
    @numProcesso VARCHAR(30),
    @tribunal NVARCHAR(100),
    @dataSentenca DATE,
    @penaMeses SMALLINT,
    @codCrime VARCHAR(10),
    @idCondenacao INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRAN;

        INSERT INTO Prisao.Condenacao (numProcesso, tribunal, dataSentenca, penaMeses, idPreso)
        VALUES (@numProcesso, @tribunal, @dataSentenca, @penaMeses, @idPreso);

        SET @idCondenacao = SCOPE_IDENTITY();

        INSERT INTO Prisao.Condenacao_Crime (idCondenacao, codCrime)
        VALUES (@idCondenacao, @codCrime);

        UPDATE Prisao.Preso SET estado = 'condenado' WHERE idPessoa = @idPreso;

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        SET @idCondenacao = NULL;
        DECLARE @msg NVARCHAR(2048) = ERROR_MESSAGE();
        RAISERROR (@msg, 16, 1);
    END CATCH
END;
GO

-- Acrescenta mais um crime a uma condenação que já existe
CREATE OR ALTER PROCEDURE Prisao.AdicionarCrime
    @idCondenacao INT,
    @codCrime VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Prisao.Condenacao_Crime (idCondenacao, codCrime)
    VALUES (@idCondenacao, @codCrime);
END;
GO

-- Destaca um guarda para um bloco num turno
CREATE OR ALTER PROCEDURE Prisao.DestacarGuarda
    @idGuarda INT,
    @idBloco INT,
    @idTurno INT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Prisao.Destacamento (idTurno, idGuarda, idBloco)
    VALUES (@idTurno, @idGuarda, @idBloco);
END;
GO

-- Atualiza os dados pessoais (serve para preso, visitante ou funcionário)
CREATE OR ALTER PROCEDURE Prisao.AtualizarPessoa
    @idPessoa INT,
    @nome NVARCHAR(100),
    @rua NVARCHAR(150),
    @codPostal CHAR(8),
    @localidade NVARCHAR(60)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Prisao.Pessoa
    SET nome = @nome, rua = @rua, codPostal = @codPostal, localidade = @localidade
    WHERE idPessoa = @idPessoa;

    IF @@ROWCOUNT = 0
        RAISERROR ('Não existe nenhuma pessoa com esse id.', 16, 1);
END;
GO
