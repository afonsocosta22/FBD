/* User Defined Functions (UDF). Correr depois do DDL. */

-- UDF escalar: quantos lugares livres tem uma cela agora.
-- Também é usada pelo trigger TR_CapacidadeCela.
CREATE OR ALTER FUNCTION Prisao.fn_LugaresLivres (@idBloco INT, @numCela SMALLINT)
RETURNS INT
AS
BEGIN
    DECLARE @capacidade INT, @ocupantes INT;

    SELECT @capacidade = capacidade
    FROM Prisao.Cela
    WHERE idBloco = @idBloco AND numero = @numCela;

    SELECT @ocupantes = COUNT(*)
    FROM Prisao.Ocupacao
    WHERE idBloco = @idBloco AND numCela = @numCela AND dataFim IS NULL;

    RETURN @capacidade - @ocupantes;
END;
GO

-- UDF inline table-valued: a pergunta do "motim".
-- Que guardas estavam de serviço num certo dia e hora? (@idBloco = NULL -> todos os blocos)
-- Exemplo: SELECT * FROM Prisao.fn_GuardasEmServico('2026-11-08', '10:30', NULL);
CREATE OR ALTER FUNCTION Prisao.fn_GuardasEmServico (@data DATE, @hora TIME(0), @idBloco INT)
RETURNS TABLE
AS
RETURN (
    SELECT nomeGuarda, patente, nomeBloco, data, horaInicio, horaFim
    FROM Prisao.vw_GuardasDestacados
    WHERE data = @data
      AND @hora >= horaInicio AND @hora < horaFim
      AND (@idBloco IS NULL OR idBloco = @idBloco)
);
GO
