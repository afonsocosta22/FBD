using System;
using System.Data;
using System.Data.SqlClient;
using System.Drawing;
using System.Windows.Forms;
using static GestaoPrisional.BaseDados;

namespace GestaoPrisional
{
    internal sealed partial class JanelaPrincipal : Form
    {
        private readonly TabControl separadores = new TabControl { Dock = DockStyle.Fill, Enabled = false };
        private readonly Button ligar = new Button { Text = "Tentar ligar", AutoSize = true };
        private readonly Label estadoLigacao = new Label { Text = "Sem ligação à p1g7", AutoSize = true };
        private readonly ToolStripStatusLabel estado = new ToolStripStatusLabel("A iniciar a ligação à p1g7…");
        private readonly TextBox pesquisa = new TextBox { Width = 110, MaxLength = 10 };
        private readonly CheckBox apenasVagas = new CheckBox { Text = "Só com vagas", AutoSize = true };
        private readonly DateTimePicker diaGuarda = new DateTimePicker { Format = DateTimePickerFormat.Short, Width = 105 };
        private readonly DateTimePicker horaGuarda = new DateTimePicker
        {
            Format = DateTimePickerFormat.Custom, CustomFormat = "HH:mm", ShowUpDown = true, Width = 65
        };
        private readonly DataGridView presos = Grelha();
        private readonly DataGridView celas = Grelha();
        private readonly DataGridView pessoas = Grelha();
        private readonly DataGridView visitas = Grelha();
        private readonly DataGridView condenacoes = Grelha();
        private readonly DataGridView guardas = Grelha();
        private readonly DataGridView historicoLocal = Grelha();
        private readonly DataGridView consultas = Grelha();
        private readonly ComboBox consulta = new ComboBox
        {
            DropDownStyle = ComboBoxStyle.DropDownList, Width = 335
        };
        private readonly DateTimePicker diaLotacao = new DateTimePicker
        {
            Format = DateTimePickerFormat.Short, Width = 115, MaxDate = DateTime.Today
        };
        private BaseDados bd;
        private bool ocupado;
        private bool filtrarTurnos;

        private const string ListarPresos = @"
SELECT p.idPreso AS ID, p.numRecluso AS [N.º recluso], p.nome AS Nome,
       p.estado AS Estado, p.nivelPerigosidade AS Perigosidade, o.nomeBloco AS Bloco,
       o.numCela AS Cela, o.dataInicio AS [Entrada na cela]
FROM Prisao.vw_Presos AS p
LEFT JOIN Prisao.vw_OcupacoesAtuais AS o ON o.idPreso = p.idPreso
WHERE @numero IS NULL OR p.numRecluso = @numero
ORDER BY p.numRecluso;";

        public JanelaPrincipal()
        {
            Text = "Gestão Prisional · FBD";
            Font = SystemFonts.MessageBoxFont;
            StartPosition = FormStartPosition.CenterScreen;
            ClientSize = new Size(1100, 675);
            MinimumSize = new Size(900, 480);

            var estrutura = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 1, RowCount = 3 };
            estrutura.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            estrutura.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            estrutura.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            var cabecalho = new FlowLayoutPanel { AutoSize = true, Dock = DockStyle.Fill, Padding = new Padding(10) };
            estadoLigacao.Margin = new Padding(10, 7, 0, 0);
            cabecalho.Controls.Add(ligar);
            cabecalho.Controls.Add(estadoLigacao);
            var barraEstado = new StatusStrip { Dock = DockStyle.Fill, SizingGrip = false };
            barraEstado.Items.Add(estado);
            estrutura.Controls.Add(cabecalho, 0, 0);
            estrutura.Controls.Add(separadores, 0, 1);
            estrutura.Controls.Add(barraEstado, 0, 2);
            Controls.Add(estrutura);

            AdicionarSeparador("Presos", presos,
                Rotulo("N.º de recluso"), pesquisa, Botao("Pesquisar", Atualizar),
                Botao("Mostrar todos", () => { pesquisa.Clear(); Atualizar(); }),
                Botao("Registar preso", RegistarPreso), Botao("Transferir", TransferirPreso),
                Botao("Ver histórico", Historico), Botao("Remover preso", RemoverPreso));
            AdicionarSeparador("Celas", celas, apenasVagas, Botao("Atualizar", Atualizar),
                Botao("Adicionar cela", AdicionarCela));
            AdicionarSeparador("Pessoas", pessoas, Botao("Atualizar", Atualizar),
                Botao("Registar visitante", RegistarVisitante), Botao("Registar guarda", () => RegistarFuncionario(true)),
                Botao("Registar funcionário", () => RegistarFuncionario(false)), Botao("Editar dados", AtualizarPessoa));
            AdicionarSeparador("Visitas", visitas, Botao("Atualizar", Atualizar),
                Botao("Autorizar visitante", AutorizarVisitante), Botao("Registar visita", RegistarVisita));
            AdicionarSeparador("Condenações", condenacoes, Botao("Atualizar", Atualizar),
                Botao("Registar condenação", RegistarCondenacao), Botao("Adicionar crime", AdicionarCrime));
            AdicionarSeparador("Guardas", guardas, Rotulo("Data e hora"), diaGuarda, horaGuarda,
                Botao("Em serviço", () => { filtrarTurnos = true; Atualizar(); }),
                Botao("Todos os turnos", () => { filtrarTurnos = false; Atualizar(); }),
                Botao("Criar turno", CriarTurno), Botao("Destacar guarda", DestacarGuarda));
            AdicionarSeparador("Histórico local", historicoLocal, Botao("Atualizar", Atualizar),
                Rotulo("Operações desta aplicação neste PC"));
            consulta.Items.AddRange(new[] {
                "Presos com visitas acima da média",
                "Autorizações sem visitas",
                "Lotação por bloco numa data",
                "Blocos com ocupação acima da média"
            });
            consulta.SelectedIndex = 0;
            var rotuloData = Rotulo("Data");
            rotuloData.Visible = diaLotacao.Visible = false;
            AdicionarSeparador("Consultas", consultas, Rotulo("Consulta"), consulta,
                rotuloData, diaLotacao, Botao("Atualizar", Atualizar));
            consulta.SelectedIndexChanged += (s, e) =>
            {
                rotuloData.Visible = diaLotacao.Visible = consulta.SelectedIndex == 2;
                ExecutarNaJanela(Atualizar);
            };
            diaLotacao.ValueChanged += (s, e) => ExecutarNaJanela(Atualizar);

            ligar.Click += (s, e) => ExecutarNaJanela(LigarAoAbrir);
            Shown += (s, e) => ExecutarNaJanela(LigarAoAbrir);
            separadores.SelectedIndexChanged += (s, e) => ExecutarNaJanela(Atualizar);
            apenasVagas.CheckedChanged += (s, e) => ExecutarNaJanela(Atualizar);
            pesquisa.KeyDown += (s, e) =>
            {
                if (e.KeyCode != Keys.Enter) return;
                e.SuppressKeyPress = true;
                ExecutarNaJanela(Atualizar);
            };
        }

        private static DataGridView Grelha()
        {
            return new DataGridView
            {
                Dock = DockStyle.Fill, ReadOnly = true, AllowUserToAddRows = false,
                AllowUserToDeleteRows = false, MultiSelect = false, RowHeadersVisible = false,
                SelectionMode = DataGridViewSelectionMode.FullRowSelect,
                AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill,
                AlternatingRowsDefaultCellStyle = new DataGridViewCellStyle { BackColor = Color.AliceBlue },
                BackgroundColor = SystemColors.Window
            };
        }

        private static Label Rotulo(string texto)
        {
            return new Label { Text = texto, AutoSize = true, Margin = new Padding(4, 8, 3, 0) };
        }

        private Button Botao(string texto, Action acao)
        {
            var botao = new Button { Text = texto, AutoSize = true };
            botao.Click += (s, e) => ExecutarNaJanela(acao);
            return botao;
        }

        private void AdicionarSeparador(string titulo, DataGridView grelha, params Control[] comandos)
        {
            var pagina = new TabPage(titulo) { Padding = new Padding(8) };
            var painel = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 1, RowCount = 2 };
            painel.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            painel.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            var barra = new FlowLayoutPanel { Dock = DockStyle.Fill, AutoSize = true, Padding = new Padding(0, 0, 0, 6) };
            barra.Controls.AddRange(comandos);
            painel.Controls.Add(barra, 0, 0);
            painel.Controls.Add(grelha, 0, 1);
            pagina.Controls.Add(painel);
            separadores.TabPages.Add(pagina);
        }

        private void ExecutarNaJanela(Action acao)
        {
            if (ocupado) return;
            ocupado = true;
            ligar.Enabled = separadores.Enabled = false;
            UseWaitCursor = true;
            try
            {
                acao();
            }
            catch (Exception erro)
            {
                // Qualquer erro aparece numa mensagem em vez de fechar a aplicação.
                estado.Text = bd == null ? "A ligação à p1g7 falhou." : "A operação falhou.";
                UseWaitCursor = false;
                MessageBox.Show(this, MensagensErro.Texto(erro), Text, MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
            finally
            {
                UseWaitCursor = false;
                ocupado = false;
                ligar.Enabled = true;
                separadores.Enabled = bd != null;
            }
        }

        private void LigarAoAbrir()
        {
            estado.Text = "A ligar à p1g7…";
            Refresh();

            var novaLigacao = new BaseDados();
            DataTable dados = novaLigacao.Consultar(ListarPresos,
                Parametro("@numero", SqlDbType.VarChar, null, 10));
            Apresentar(presos, dados);
            bd = novaLigacao;
            estadoLigacao.Text = "Ligado à p1g7";
            ligar.Visible = false;
            AtualizarEstado(dados.Rows.Count);
        }

        private void Preencher(DataGridView grelha, string sql, params SqlParameter[] parametros)
        {
            estado.Text = "A consultar a base de dados…";
            DataTable dados = bd.Consultar(sql, parametros);
            Apresentar(grelha, dados);
            AtualizarEstado(dados.Rows.Count);
        }

        private void AtualizarEstado(int total)
        {
            estado.Text = total == 1 ? "1 resultado" : total + " resultados";
        }

        private static void Apresentar(DataGridView grelha, DataTable dados)
        {
            grelha.DataSource = dados;
            foreach (DataGridViewColumn coluna in grelha.Columns)
            {
                if (dados.Columns[coluna.DataPropertyName].DataType == typeof(DateTime))
                    coluna.DefaultCellStyle.Format = coluna.Name == "Data e hora" ? "dd/MM/yyyy HH:mm" : "dd/MM/yyyy";
                if (dados.Columns[coluna.DataPropertyName].DataType == typeof(TimeSpan))
                    coluna.DefaultCellStyle.Format = @"hh\:mm";
                if (coluna.Name == "Ocupação (%)")
                    coluna.DefaultCellStyle.Format = "N2";
                if (coluna.Name == "ID")
                    coluna.Visible = false;
            }
        }

        private void AtualizarConsulta()
        {
            consultas.DataSource = null;
            switch (consulta.SelectedIndex)
            {
                case 0:
                    // A média também inclui os presos sem visitas.
                    Preencher(consultas, @"WITH VisitasPorPreso AS (
                        SELECT p.idPessoa, p.numRecluso, COUNT(v.idVisita) AS totalVisitas
                        FROM Prisao.Preso AS p
                        LEFT JOIN Prisao.Visita AS v ON v.idPreso = p.idPessoa
                        GROUP BY p.idPessoa, p.numRecluso
                    )
                    SELECT vp.numRecluso AS [N.º recluso], pe.nome AS Preso, vp.totalVisitas AS Visitas
                    FROM VisitasPorPreso AS vp
                    JOIN Prisao.Pessoa AS pe ON pe.idPessoa = vp.idPessoa
                    WHERE vp.totalVisitas > (
                        SELECT AVG(CAST(totalVisitas AS DECIMAL(18, 4))) FROM VisitasPorPreso
                    )
                    ORDER BY vp.totalVisitas DESC, vp.numRecluso;");
                    break;
                case 1:
                    Preencher(consultas, @"SELECT p.numRecluso AS [N.º recluso], preso.nome AS Preso,
                        visitante.nome AS Visitante, a.grauParentesco AS Relação,
                        a.dataAutorizacao AS [Data de autorização]
                        FROM Prisao.Autorizacao AS a
                        JOIN Prisao.Preso AS p ON p.idPessoa = a.idPreso
                        JOIN Prisao.Pessoa AS preso ON preso.idPessoa = p.idPessoa
                        JOIN Prisao.Pessoa AS visitante ON visitante.idPessoa = a.idVisitante
                        WHERE NOT EXISTS (
                            SELECT 1 FROM Prisao.Visita AS v
                            WHERE v.idPreso = a.idPreso AND v.idVisitante = a.idVisitante
                        )
                        ORDER BY a.dataAutorizacao, p.numRecluso, visitante.nome;");
                    break;
                case 2:
                    // Contar por cela antes de somar por bloco evita duplicar a capacidade.
                    Preencher(consultas, @"WITH Lotacao AS (
                        SELECT c.idBloco, c.numero, c.capacidade, COUNT(o.idPreso) AS ocupantes
                        FROM Prisao.Cela AS c
                        LEFT JOIN Prisao.Ocupacao AS o ON o.idBloco = c.idBloco AND o.numCela = c.numero
                            AND o.dataInicio <= @data AND (o.dataFim IS NULL OR o.dataFim >= @data)
                        GROUP BY c.idBloco, c.numero, c.capacidade
                    )
                    SELECT @data AS Data, b.nome AS Bloco, COUNT(*) AS Celas,
                           SUM(l.capacidade) AS Capacidade, SUM(l.ocupantes) AS Ocupantes,
                           SUM(l.capacidade) - SUM(l.ocupantes) AS Vagas,
                           CAST(100.0 * SUM(l.ocupantes) / NULLIF(SUM(l.capacidade), 0)
                                AS DECIMAL(6, 2)) AS [Ocupação (%)]
                    FROM Lotacao AS l
                    JOIN Prisao.Bloco AS b ON b.idBloco = l.idBloco
                    GROUP BY b.idBloco, b.nome
                    ORDER BY [Ocupação (%)] DESC, b.nome;",
                        Parametro("@data", SqlDbType.Date, diaLotacao.Value.Date));
                    break;
                case 3:
                    // Q15 compara as percentagens de ocupação atuais dos blocos.
                    Preencher(consultas, @"WITH LotacaoBlocos AS (
                        SELECT nomeBloco, SUM(capacidade) AS capacidadeTotal,
                               SUM(ocupantes) AS totalPresos,
                               100.0 * SUM(ocupantes) / SUM(capacidade) AS percentagemOcupacao
                        FROM Prisao.vw_LotacaoCelas
                        GROUP BY nomeBloco
                    )
                    SELECT nomeBloco AS Bloco, capacidadeTotal AS Capacidade,
                           totalPresos AS Ocupantes, percentagemOcupacao AS [Ocupação (%)]
                    FROM LotacaoBlocos
                    WHERE percentagemOcupacao > (SELECT AVG(percentagemOcupacao) FROM LotacaoBlocos)
                    ORDER BY percentagemOcupacao DESC;");
                    break;
            }
        }

        private void Atualizar()
        {
            if (bd == null) return;
            switch (separadores.SelectedIndex)
            {
                case 0:
                    Preencher(presos, ListarPresos,
                        Parametro("@numero", SqlDbType.VarChar, FormularioDados.VazioComoNulo(pesquisa), 10));
                    break;
                case 1:
                    const string colunasCelas = @"SELECT nomeBloco AS Bloco, numCela AS Cela, tipo AS Tipo,
                        nivelSeguranca AS Segurança, capacidade AS Capacidade, ocupantes AS Ocupantes,
                        lugaresLivres AS Vagas ";
                    string origem = apenasVagas.Checked ? "Prisao.vw_CelasDisponiveis" : "Prisao.vw_LotacaoCelas";
                    Preencher(celas, colunasCelas + "FROM " + origem + " ORDER BY nomeBloco, numCela;");
                    break;
                case 2:
                    Preencher(pessoas, @"SELECT pe.idPessoa AS ID, pe.nome AS Nome, pe.NIF,
                        CASE WHEN p.idPessoa IS NOT NULL THEN N'Preso'
                             WHEN v.idPessoa IS NOT NULL THEN N'Visitante'
                             WHEN g.idPessoa IS NOT NULL THEN N'Guarda'
                             WHEN f.idPessoa IS NOT NULL THEN N'Funcionário' ELSE N'Sem papel' END AS Papel,
                        f.numFuncionario AS [N.º funcionário], f.cargo AS Cargo, g.patente AS Patente,
                        pe.rua AS Rua, pe.codPostal AS [Código postal], pe.localidade AS Localidade
                        FROM Prisao.Pessoa AS pe
                        LEFT JOIN Prisao.Preso AS p ON p.idPessoa = pe.idPessoa
                        LEFT JOIN Prisao.Visitante AS v ON v.idPessoa = pe.idPessoa
                        LEFT JOIN Prisao.Funcionario AS f ON f.idPessoa = pe.idPessoa
                        LEFT JOIN Prisao.Guarda AS g ON g.idPessoa = pe.idPessoa ORDER BY pe.nome;");
                    break;
                case 3:
                    Preencher(visitas, @"SELECT dataHora AS [Data e hora], duracaoMin AS [Minutos],
                        numRecluso AS [N.º recluso], nomePreso AS Preso, nomeVisitante AS Visitante,
                        grauParentesco AS Relação, nomeGuarda AS Guarda
                        FROM Prisao.vw_Visitas ORDER BY dataHora DESC, idVisita DESC;");
                    break;
                case 4:
                    Preencher(condenacoes, @"SELECT idCondenacao AS ID, numProcesso AS Processo,
                        nomePreso AS Preso, tribunal AS Tribunal, dataSentenca AS Sentença,
                        penaMeses AS [Pena (meses)], crime AS Crime
                        FROM Prisao.vw_Condenacoes ORDER BY dataSentenca DESC, idCondenacao, codCrime;");
                    break;
                case 5:
                    if (filtrarTurnos)
                        Preencher(guardas, @"SELECT nomeGuarda AS Guarda, patente AS Patente,
                            nomeBloco AS Bloco, data AS Data, horaInicio AS Início, horaFim AS Fim
                            FROM Prisao.fn_GuardasEmServico(@data, @hora, NULL) ORDER BY nomeBloco, nomeGuarda;",
                            Parametro("@data", SqlDbType.Date, diaGuarda.Value.Date),
                            Parametro("@hora", SqlDbType.Time, FormularioDados.HoraDe(horaGuarda)));
                    else
                        // LEFT JOIN: os turnos ainda sem guardas também aparecem (com o guarda vazio).
                        Preencher(guardas, @"SELECT t.data AS Data, t.horaInicio AS Início, t.horaFim AS Fim,
                            g.nomeGuarda AS Guarda, g.patente AS Patente, g.nomeBloco AS Bloco
                            FROM Prisao.Turno AS t
                            LEFT JOIN Prisao.vw_GuardasDestacados AS g ON g.idTurno = t.idTurno
                            ORDER BY t.data DESC, t.horaInicio, g.nomeBloco, g.nomeGuarda;");
                    break;
                case 6:
                    var dados = HistoricoLocal.Ler();
                    Apresentar(historicoLocal, dados);
                    AtualizarEstado(dados.Rows.Count);
                    break;
                case 7:
                    AtualizarConsulta();
                    break;
            }
        }
    }
}
