/* Operações que a futura interface poderá executar com EXEC e parâmetros.
   Requer DDL + views + triggers. Nunca concatenar texto do utilizador em SQL.
   As operações compostas usam uma transação: ou ficam completas ou são anuladas.
   Em caso de erro, os CATCH anulam também uma eventual transação do chamador.
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Parâmetro em forma de tabela: permite fornecer vários crimes sem texto SQL.
IF TYPE_ID(N'Prisao.ListaCrimes') IS NULL
    EXEC(N'CREATE TYPE Prisao.ListaCrimes AS TABLE (
        codCrime VARCHAR(10) NOT NULL PRIMARY KEY
    );');
GO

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
    SET XACT_ABORT ON;
    SET @idPreso = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NULLIF(LTRIM(RTRIM(@nome)), N'') IS NULL
            THROW 51100, N'O nome é obrigatório.', 1;
        IF @dataEntrada IS NULL OR @dataEntrada < @dataNascimento
            THROW 51101, N'A data de entrada tem de ser igual ou posterior ao nascimento.', 1;

        INSERT INTO Prisao.Pessoa (NIF, nome, dataNascimento, rua, codPostal, localidade)
        VALUES (@NIF, @nome, @dataNascimento, @rua, @codPostal, @localidade);
        SET @idPreso = CONVERT(INT, SCOPE_IDENTITY());

        INSERT INTO Prisao.Preso (idPessoa, numRecluso, estado, nivelPerigosidade)
        VALUES (@idPreso, @numRecluso, @estado, @nivelPerigosidade);
        INSERT INTO Prisao.Ocupacao (idBloco, numCela, idPreso, dataInicio, dataFim)
        VALUES (@idBloco, @numCela, @idPreso, @dataEntrada, NULL);

        IF NULLIF(LTRIM(RTRIM(@contacto)), '') IS NOT NULL
            INSERT INTO Prisao.Pessoa_Contacto (idPessoa, contacto) VALUES (@idPreso, @contacto);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SET @idPreso = NULL;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE Prisao.TransferirPreso
    @idPreso INT,
    @idBlocoDestino INT,
    @numCelaDestino SMALLINT,
    @dataTransferencia DATE
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @inicio DATE, @blocoAtual INT, @celaAtual SMALLINT;
        SELECT @inicio = dataInicio, @blocoAtual = idBloco, @celaAtual = numCela
        FROM Prisao.Ocupacao WITH (UPDLOCK, HOLDLOCK)
        WHERE idPreso = @idPreso AND dataFim IS NULL;

        IF @inicio IS NULL
            THROW 51110, N'O preso não existe ou não tem uma ocupação atual.', 1;
        IF @dataTransferencia IS NULL OR @dataTransferencia <= @inicio
           OR @dataTransferencia > CAST(GETDATE() AS DATE)
            THROW 51111, N'A transferência tem de ser posterior à entrada atual e não pode ser futura.', 1;
        IF @blocoAtual = @idBlocoDestino AND @celaAtual = @numCelaDestino
            THROW 51112, N'O preso já ocupa a cela de destino.', 1;

        UPDATE Prisao.Ocupacao
        SET dataFim = DATEADD(DAY, -1, @dataTransferencia)
        WHERE idPreso = @idPreso AND dataInicio = @inicio;

        -- FK e triggers verificam a existência da cela, a lotação e o histórico.
        INSERT INTO Prisao.Ocupacao (idBloco, numCela, idPreso, dataInicio, dataFim)
        VALUES (@idBlocoDestino, @numCelaDestino, @idPreso, @dataTransferencia, NULL);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE Prisao.RegistarVisitante
    @NIF CHAR(9),
    @nome NVARCHAR(100),
    @dataNascimento DATE,
    @dataRegisto DATE = NULL,
    @rua NVARCHAR(150) = NULL,
    @codPostal CHAR(8) = NULL,
    @localidade NVARCHAR(60) = NULL,
    @contacto VARCHAR(100) = NULL,
    @idVisitante INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @idVisitante = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NULLIF(LTRIM(RTRIM(@nome)), N'') IS NULL
            THROW 51100, N'O nome é obrigatório.', 1;
        SET @dataRegisto = COALESCE(@dataRegisto, CAST(GETDATE() AS DATE));
        IF @dataRegisto < @dataNascimento OR @dataRegisto > CAST(GETDATE() AS DATE)
            THROW 51120, N'A data de registo tem de estar entre o nascimento e hoje.', 1;

        INSERT INTO Prisao.Pessoa (NIF, nome, dataNascimento, rua, codPostal, localidade)
        VALUES (@NIF, @nome, @dataNascimento, @rua, @codPostal, @localidade);
        SET @idVisitante = CONVERT(INT, SCOPE_IDENTITY());
        INSERT INTO Prisao.Visitante (idPessoa, dataRegisto) VALUES (@idVisitante, @dataRegisto);
        IF NULLIF(LTRIM(RTRIM(@contacto)), '') IS NOT NULL
            INSERT INTO Prisao.Pessoa_Contacto (idPessoa, contacto) VALUES (@idVisitante, @contacto);
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SET @idVisitante = NULL;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE Prisao.AutorizarVisitante
    @idPreso INT,
    @idVisitante INT,
    @grauParentesco VARCHAR(30),
    @dataAutorizacao DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NULLIF(LTRIM(RTRIM(@grauParentesco)), '') IS NULL
        THROW 51130, N'Indique o parentesco ou a relação com o preso.', 1;
    INSERT INTO Prisao.Autorizacao (idPreso, idVisitante, grauParentesco, dataAutorizacao)
    VALUES (@idPreso, @idVisitante, @grauParentesco,
            COALESCE(@dataAutorizacao, CAST(GETDATE() AS DATE)));
END;
GO

CREATE OR ALTER PROCEDURE Prisao.RegistarVisita
    @idPreso INT,
    @idVisitante INT,
    @idGuarda INT,
    @dataHora DATETIME2(0),
    @duracaoMin SMALLINT,
    @idVisita INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @idVisita = NULL;
    -- As FKs, CHECKs e triggers também protegem INSERTs feitos fora da procedure.
    INSERT INTO Prisao.Visita (dataHora, duracaoMin, idPreso, idVisitante, idGuarda)
    VALUES (@dataHora, @duracaoMin, @idPreso, @idVisitante, @idGuarda);
    SET @idVisita = CONVERT(INT, SCOPE_IDENTITY());
END;
GO

CREATE OR ALTER PROCEDURE Prisao.RegistarCondenacao
    @idPreso INT,
    @numProcesso VARCHAR(30),
    @tribunal NVARCHAR(100),
    @dataSentenca DATE,
    @penaMeses SMALLINT,
    @crimes Prisao.ListaCrimes READONLY,
    @idCondenacao INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @idCondenacao = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM @crimes)
            THROW 51140, N'A condenação precisa de pelo menos um crime.', 1;
        IF NULLIF(LTRIM(RTRIM(@numProcesso)), '') IS NULL
           OR NULLIF(LTRIM(RTRIM(@tribunal)), N'') IS NULL
            THROW 51141, N'O número de processo e o tribunal são obrigatórios.', 1;
        IF @dataSentenca > CAST(GETDATE() AS DATE)
            THROW 51142, N'A sentença não pode ter uma data futura.', 1;

        INSERT INTO Prisao.Condenacao (numProcesso, tribunal, dataSentenca, penaMeses, idPreso)
        VALUES (@numProcesso, @tribunal, @dataSentenca, @penaMeses, @idPreso);
        SET @idCondenacao = CONVERT(INT, SCOPE_IDENTITY());
        INSERT INTO Prisao.Condenacao_Crime (idCondenacao, codCrime)
        SELECT @idCondenacao, codCrime FROM @crimes;
        UPDATE Prisao.Preso SET estado = 'condenado' WHERE idPessoa = @idPreso;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SET @idCondenacao = NULL;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE Prisao.DestacarGuarda
    @idGuarda INT,
    @idBloco INT,
    @idTurno INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    INSERT INTO Prisao.Destacamento (idTurno, idGuarda, idBloco)
    VALUES (@idTurno, @idGuarda, @idBloco);
END;
GO

CREATE OR ALTER PROCEDURE Prisao.AtualizarDadosPessoa
    @idPessoa INT,
    @NIF CHAR(9),
    @nome NVARCHAR(100),
    @dataNascimento DATE,
    @rua NVARCHAR(150) = NULL,
    @codPostal CHAR(8) = NULL,
    @localidade NVARCHAR(60) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NULLIF(LTRIM(RTRIM(@nome)), N'') IS NULL
        THROW 51100, N'O nome é obrigatório.', 1;
    -- Atualização completa: NULL nos campos opcionais apaga o valor anterior.
    UPDATE Prisao.Pessoa
    SET NIF = @NIF, nome = @nome, dataNascimento = @dataNascimento,
        rua = @rua, codPostal = @codPostal, localidade = @localidade
    WHERE idPessoa = @idPessoa;
    IF @@ROWCOUNT = 0 THROW 51150, N'A pessoa indicada não existe.', 1;
END;
GO

CREATE OR ALTER PROCEDURE Prisao.ConsultarPreso
    @numRecluso VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.idPreso, p.numRecluso, p.nome, p.NIF, p.dataNascimento,
           p.rua, p.codPostal, p.localidade, p.estado, p.nivelPerigosidade,
           o.idBloco, o.nomeBloco, o.numCela, o.dataInicio
    FROM Prisao.vw_Presos AS p
    LEFT JOIN Prisao.vw_OcupacoesAtuais AS o ON o.idPreso = p.idPreso
    WHERE p.numRecluso = @numRecluso;
END;
GO
