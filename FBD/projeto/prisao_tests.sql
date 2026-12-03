/* Testes de integração para SQL Server, com dados de prisao_insert.sql.
   Executar numa BD de teste cujo nome termine em _Teste (ex.: p1g7_Teste).
   Cada caso corre numa transação independente e termina com ROLLBACK.
   Os valores IDENTITY consumidos NÃO são recuperados pelo ROLLBACK.
   Não há GO: as guardas iniciais impedem a execução do resto do lote.
   Erro esperado = 0 significa sucesso. Qualquer outro erro faz falhar o teste.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF RIGHT(DB_NAME(), 6) <> N'_Teste'
    THROW 51300, N'Execute os testes numa base de dados com nome terminado em _Teste.', 1;
IF @@TRANCOUNT <> 0
    THROW 51301, N'Feche a transação aberta antes de executar os testes.', 1;
IF (SELECT COUNT(*) FROM Prisao.Preso WHERE numRecluso IN ('R001', 'R002', 'R003')) <> 3
   OR (SELECT COUNT(*) FROM Prisao.Visita) <> 5
   OR (SELECT COUNT(*) FROM Prisao.Pessoa) <> 9
   OR (SELECT COUNT(*) FROM Prisao.Cela) <> 4
    THROW 51302, N'Prepare uma BD de teste nova com os dados de demonstração.', 1;

DECLARE @testes TABLE (
    numero INT IDENTITY PRIMARY KEY,
    nome NVARCHAR(160) NOT NULL,
    erroEsperado INT NOT NULL,
    comando NVARCHAR(MAX) NOT NULL
);
DECLARE @resultados TABLE (
    numero INT, nome NVARCHAR(160), resultado VARCHAR(10),
    erroEsperado INT, erroObtido INT, detalhe NVARCHAR(2048)
);

-- Os identificadores são pesquisados por chaves de negócio, não por IDENTITY.
DECLARE @preparacao NVARCHAR(MAX) = N'
DECLARE @p1 INT = (SELECT idPessoa FROM Prisao.Preso WHERE numRecluso = ''R001'');
DECLARE @p2 INT = (SELECT idPessoa FROM Prisao.Preso WHERE numRecluso = ''R002'');
DECLARE @p3 INT = (SELECT idPessoa FROM Prisao.Preso WHERE numRecluso = ''R003'');
DECLARE @v1 INT = (SELECT idPessoa FROM Prisao.Pessoa WHERE NIF = ''900000004'');
DECLARE @v2 INT = (SELECT idPessoa FROM Prisao.Pessoa WHERE NIF = ''900000005'');
DECLARE @g1 INT = (SELECT idPessoa FROM Prisao.Funcionario WHERE numFuncionario = 101);
DECLARE @g2 INT = (SELECT idPessoa FROM Prisao.Funcionario WHERE numFuncionario = 102);
DECLARE @a INT = (SELECT idBloco FROM Prisao.Bloco WHERE nome = N''Bloco A'');
DECLARE @b INT = (SELECT idBloco FROM Prisao.Bloco WHERE nome = N''Bloco B'');
DECLARE @t1 INT = (SELECT idTurno FROM Prisao.Turno WHERE data = ''20261108'' AND horaInicio = ''08:00'');
DECLARE @t2 INT = (SELECT idTurno FROM Prisao.Turno WHERE data = ''20261108'' AND horaInicio = ''16:00'');
';

INSERT INTO @testes (nome, erroEsperado, comando) VALUES
(N'Views: presos, vagas, visitas e penas sem duplicação', 0, N'
IF (SELECT COUNT(*) FROM Prisao.vw_Presos) <> 3
 OR (SELECT COUNT(*) FROM Prisao.vw_OcupacoesAtuais) <> 3
 OR (SELECT COUNT(*) FROM Prisao.vw_CelasDisponiveis) <> 3
 OR (SELECT COUNT(*) FROM Prisao.vw_Visitas) <> 5
 OR (SELECT SUM(penaMeses) FROM Prisao.Condenacao) <> 60
    THROW 51999, N''Resultados das views inesperados.'', 1;'),

(N'NIF repetido é rejeitado', 2627, N'
INSERT INTO Prisao.Pessoa (NIF, nome, dataNascimento)
VALUES (''900000001'', N''Duplicado'', ''19800101'');'),

(N'Preso sem Pessoa é rejeitado pela FK', 547, N'
INSERT INTO Prisao.Preso VALUES (-1, ''T_FK'', ''preventivo'', 1);'),

(N'NIF com letras é rejeitado pelo CHECK', 547, N'
INSERT INTO Prisao.Pessoa (NIF, nome, dataNascimento)
VALUES (''ABC000001'', N''Inválido'', ''19800101'');'),

(N'Duas ocupações abertas são rejeitadas pelo UNIQUE', 2627, N'
INSERT INTO Prisao.Ocupacao VALUES (@a, 2, @p1, ''20261101'', NULL);'),

(N'Histórico sobreposto do mesmo preso é rejeitado', 51001, N'
INSERT INTO Prisao.Ocupacao VALUES (@a, 2, @p1, ''20260415'', ''20260420'');'),

(N'Cela cheia rejeita alteração de ocupação', 51002, N'
UPDATE Prisao.Ocupacao SET idBloco = @b, numCela = 1
WHERE idPreso = @p3 AND dataFim IS NULL;'),

(N'Capacidade é verificada também em períodos históricos', 51002, N'
INSERT INTO Prisao.Ocupacao VALUES (@b, 1, @p3, ''20260510'', ''20260520'');'),

(N'Reduzir capacidade não pode invalidar o histórico', 51002, N'
UPDATE Prisao.Cela SET capacidade = 1 WHERE idBloco = @a AND numero = 1;'),

(N'Preso não pode tornar-se Visitante', 51010, N'
INSERT INTO Prisao.Visitante (idPessoa) VALUES (@p1);'),

(N'Visitante não pode tornar-se Funcionário', 51010, N'
INSERT INTO Prisao.Funcionario VALUES (@v1, 999, ''20260101'', N''Administrativo'');'),

(N'Funcionário não pode tornar-se Preso', 51010, N'
INSERT INTO Prisao.Preso VALUES (@g1, ''T_ROLE'', ''preventivo'', 1);'),

(N'Visita sem autorização é rejeitada pela FK', 547, N'
INSERT INTO Prisao.Visita (dataHora, duracaoMin, idPreso, idVisitante, idGuarda)
VALUES (''20261110'', 30, @p1, @v2, @g1);'),

(N'Visita anterior à autorização é rejeitada', 51020, N'
EXEC Prisao.RegistarVisita @p1, @v1, @g1, ''20260901'', 30;'),

(N'Alterar autorização não pode invalidar visitas', 51020, N'
UPDATE Prisao.Autorizacao SET dataAutorizacao = ''20261110''
WHERE idPreso = @p1 AND idVisitante = @v1;'),

(N'Registar uma visita autorizada', 0, N'
DECLARE @id INT;
EXEC Prisao.RegistarVisita @p1, @v1, @g1, ''20261110T10:00:00'', 30, @id OUTPUT;
IF NOT EXISTS (SELECT 1 FROM Prisao.Visita WHERE idVisita = @id AND idPreso = @p1)
    THROW 51999, N''A visita não foi registada.'', 1;'),

(N'Mesmo guarda em dois blocos no mesmo turno é rejeitado', 2627, N'
EXEC Prisao.DestacarGuarda @g1, @a, @t1;'),

(N'Turnos diferentes com horários sobrepostos são rejeitados', 51030, N'
INSERT INTO Prisao.Turno VALUES (''20261108'', ''12:00'', ''18:00'');
DECLARE @t INT = CONVERT(INT, SCOPE_IDENTITY());
EXEC Prisao.DestacarGuarda @g1, @a, @t;'),

(N'Turnos adjacentes são permitidos', 0, N'
INSERT INTO Prisao.Turno VALUES (''20261108'', ''23:59'', ''02:00'');
DECLARE @t INT = CONVERT(INT, SCOPE_IDENTITY());
EXEC Prisao.DestacarGuarda @g1, @a, @t;
IF NOT EXISTS (SELECT 1 FROM Prisao.Destacamento WHERE idTurno = @t AND idGuarda = @g1)
    THROW 51999, N''O turno adjacente não foi registado.'', 1;'),

(N'Sobreposição noturna entre dias diferentes é rejeitada', 51030, N'
INSERT INTO Prisao.Turno VALUES (''20261109'', ''22:00'', ''06:00'');
DECLARE @noite INT = CONVERT(INT, SCOPE_IDENTITY());
INSERT INTO Prisao.Turno VALUES (''20261110'', ''05:00'', ''08:00'');
DECLARE @manha INT = CONVERT(INT, SCOPE_IDENTITY());
INSERT INTO Prisao.Destacamento VALUES (@noite, @g1, @a), (@manha, @g1, @b);'),

(N'Alterar um turno não pode criar sobreposição', 51030, N'
UPDATE Prisao.Turno SET horaInicio = ''15:00'' WHERE idTurno = @t2;'),

(N'Transferência fecha histórico e cria nova ocupação', 0, N'
EXEC Prisao.TransferirPreso @p2, @a, 2, ''20261110'';
IF NOT EXISTS (SELECT 1 FROM Prisao.Ocupacao WHERE idPreso = @p2
               AND dataInicio = ''20260305'' AND dataFim = ''20261109'')
 OR NOT EXISTS (SELECT 1 FROM Prisao.Ocupacao WHERE idPreso = @p2
                AND idBloco = @a AND numCela = 2 AND dataInicio = ''20261110'' AND dataFim IS NULL)
    THROW 51999, N''Histórico da transferência incorreto.'', 1;'),

(N'Transferência para cela cheia falha', 51002, N'
EXEC Prisao.TransferirPreso @p2, @b, 1, ''20261110'';'),

(N'Após falha, a ocupação original mantém-se', 0, N'
IF NOT EXISTS (SELECT 1 FROM Prisao.Ocupacao WHERE idPreso = @p2
               AND idBloco = @a AND numCela = 1 AND dataInicio = ''20260305'' AND dataFim IS NULL)
    THROW 51999, N''A transferência falhada alterou a ocupação original.'', 1;'),

(N'Transferência no próprio dia da entrada é rejeitada', 51111, N'
EXEC Prisao.TransferirPreso @p2, @a, 2, ''20260305'';'),

(N'RegistarPreso cria Pessoa, Preso, Ocupacao e Contacto', 0, N'
DECLARE @id INT;
EXEC Prisao.RegistarPreso @NIF = ''990000001'', @nome = N''Teste Preso'',
 @dataNascimento = ''19800101'', @numRecluso = ''T001'', @estado = ''preventivo'',
 @nivelPerigosidade = 1, @idBloco = @a, @numCela = 2, @dataEntrada = ''20261101'',
 @contacto = ''910999001'', @idPreso = @id OUTPUT;
IF NOT EXISTS (SELECT 1 FROM Prisao.Pessoa WHERE idPessoa = @id)
 OR NOT EXISTS (SELECT 1 FROM Prisao.Preso WHERE idPessoa = @id)
 OR NOT EXISTS (SELECT 1 FROM Prisao.Ocupacao WHERE idPreso = @id AND dataFim IS NULL)
 OR NOT EXISTS (SELECT 1 FROM Prisao.Pessoa_Contacto WHERE idPessoa = @id)
    THROW 51999, N''Registo composto incompleto.'', 1;'),

(N'RegistarPreso em cela cheia anula todo o registo', 51002, N'
EXEC Prisao.RegistarPreso @NIF = ''990000002'', @nome = N''Teste Falha'',
 @dataNascimento = ''19800101'', @numRecluso = ''T002'', @estado = ''preventivo'',
 @nivelPerigosidade = 1, @idBloco = @b, @numCela = 1, @dataEntrada = ''20261101'';'),

(N'Falha no registo não deixa uma Pessoa órfã', 0, N'
IF EXISTS (SELECT 1 FROM Prisao.Pessoa WHERE NIF = ''990000002'')
    THROW 51999, N''Foi deixada uma Pessoa de um registo falhado.'', 1;'),

(N'Criar visitante, autorização e visita através das procedures', 0, N'
DECLARE @id INT;
EXEC Prisao.RegistarVisitante @NIF = ''990000003'', @nome = N''Teste Visitante'',
 @dataNascimento = ''19800101'', @dataRegisto = ''20261001'', @idVisitante = @id OUTPUT;
EXEC Prisao.AutorizarVisitante @p1, @id, ''amigo'', ''20261002'';
EXEC Prisao.RegistarVisita @p1, @id, @g1, ''20261110T10:00:00'', 30;
IF NOT EXISTS (SELECT 1 FROM Prisao.Visita WHERE idPreso = @p1 AND idVisitante = @id)
    THROW 51999, N''O processo de visita ficou incompleto.'', 1;'),

(N'Condenação sem crimes é rejeitada', 51140, N'
DECLARE @crimes Prisao.ListaCrimes;
EXEC Prisao.RegistarCondenacao @p2, ''TEST-VAZIO'', N''Tribunal Teste'', ''20261101'', 12, @crimes;'),

(N'Condenação com vários crimes atualiza o estado do preso', 0, N'
DECLARE @crimes Prisao.ListaCrimes, @id INT;
INSERT INTO @crimes VALUES (''CR01''), (''CR02'');
EXEC Prisao.RegistarCondenacao @p2, ''TEST-OK'', N''Tribunal Teste'', ''20261101'', 12, @crimes, @id OUTPUT;
IF (SELECT COUNT(*) FROM Prisao.Condenacao_Crime WHERE idCondenacao = @id) <> 2
 OR NOT EXISTS (SELECT 1 FROM Prisao.Preso WHERE idPessoa = @p2 AND estado = ''condenado'')
    THROW 51999, N''Condenação ou estado incorreto.'', 1;'),

(N'Crime inexistente impede toda a condenação', 547, N'
DECLARE @crimes Prisao.ListaCrimes;
INSERT INTO @crimes VALUES (''CR_NAO'');
EXEC Prisao.RegistarCondenacao @p2, ''TEST-FALHA'', N''Tribunal Teste'', ''20261101'', 12, @crimes;'),

(N'Falha na condenação não altera estado nem deixa registos', 0, N'
IF EXISTS (SELECT 1 FROM Prisao.Condenacao WHERE numProcesso = ''TEST-FALHA'')
 OR NOT EXISTS (SELECT 1 FROM Prisao.Preso WHERE idPessoa = @p2 AND estado = ''preventivo'')
    THROW 51999, N''Condenação falhada deixou alterações.'', 1;'),

(N'Não é possível apagar o último crime de uma condenação', 51040, N'
DELETE FROM Prisao.Condenacao_Crime
WHERE idCondenacao = (SELECT idCondenacao FROM Prisao.Condenacao WHERE numProcesso = ''PROC-002'');'),

(N'Apagar uma condenação inteira permite o DELETE em cascata', 0, N'
DECLARE @id INT = (SELECT idCondenacao FROM Prisao.Condenacao WHERE numProcesso = ''PROC-002'');
DELETE FROM Prisao.Condenacao WHERE idCondenacao = @id;
IF EXISTS (SELECT 1 FROM Prisao.Condenacao_Crime WHERE idCondenacao = @id)
    THROW 51999, N''A eliminação em cascata falhou.'', 1;'),

(N'Atualizar dados pessoais e consultar preso', 0, N'
EXEC Prisao.AtualizarDadosPessoa @p1, ''900000001'', N''Nome de Teste'', ''19920410'';
IF NOT EXISTS (SELECT 1 FROM Prisao.vw_Presos WHERE idPreso = @p1 AND nome = N''Nome de Teste'')
    THROW 51999, N''O nome não foi atualizado.'', 1;
EXEC Prisao.ConsultarPreso ''R001'';'),

(N'Atualizar pessoa inexistente devolve erro explícito', 51150, N'
EXEC Prisao.AtualizarDadosPessoa -1, ''990000004'', N''Inexistente'', ''19800101'';'),

(N'Ocupação futura não é confundida com ocupação atual', 51003, N'
UPDATE Prisao.Ocupacao SET dataInicio = DATEADD(DAY, 1, CAST(GETDATE() AS DATE))
WHERE idPreso = @p3 AND dataFim IS NULL;'),

(N'INSERT com várias linhas não ultrapassa capacidade', 51002, N'
INSERT INTO Prisao.Ocupacao VALUES
(@a, 2, @p1, ''20200101'', ''20200110''),
(@a, 2, @p2, ''20200101'', ''20200110'');'),

(N'INSERT com várias ocupações válidas é aceite', 0, N'
INSERT INTO Prisao.Ocupacao VALUES
(@a, 2, @p1, ''20200101'', ''20200110''),
(@a, 2, @p2, ''20200111'', ''20200120'');
IF (SELECT COUNT(*) FROM Prisao.Ocupacao WHERE idBloco = @a AND numCela = 2) <> 2
    THROW 51999, N''As ocupações válidas não foram inseridas.'', 1;'),

(N'Uma visita inválida rejeita todo um INSERT com várias linhas', 51020, N'
INSERT INTO Prisao.Visita (dataHora, duracaoMin, idPreso, idVisitante, idGuarda) VALUES
(''20261110T10:00:00'', 30, @p1, @v1, @g1),
(''20260901T10:00:00'', 30, @p1, @v1, @g1);'),

(N'Especialização disjunta verifica todas as linhas', 51010, N'
INSERT INTO Prisao.Visitante (idPessoa) VALUES (@p1), (@g1);');

DECLARE @numero INT = 1, @nome NVARCHAR(160), @esperado INT,
        @comando NVARCHAR(MAX), @sql NVARCHAR(MAX), @obtido INT, @detalhe NVARCHAR(2048);
WHILE @numero <= (SELECT COUNT(*) FROM @testes)
BEGIN
    SELECT @nome = nome, @esperado = erroEsperado, @comando = comando
    FROM @testes WHERE numero = @numero;
    SET @obtido = 0;
    SET @detalhe = NULL;
    SET @sql = @preparacao + @comando;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC sys.sp_executesql @sql;
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    END TRY
    BEGIN CATCH
        SELECT @obtido = ERROR_NUMBER(), @detalhe = ERROR_MESSAGE();
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    END CATCH;
    INSERT INTO @resultados VALUES
        (@numero, @nome, CASE WHEN @obtido = @esperado THEN 'PASSOU' ELSE 'FALHOU' END,
         @esperado, @obtido, @detalhe);
    SET @numero += 1;
END;

SELECT numero, nome, resultado, erroEsperado, erroObtido, detalhe
FROM @resultados ORDER BY numero;
SELECT resultado, COUNT(*) AS total FROM @resultados GROUP BY resultado;
IF EXISTS (SELECT 1 FROM @resultados WHERE resultado = 'FALHOU')
    THROW 51998, N'Existem testes falhados. Consulte a tabela de resultados.', 1;
