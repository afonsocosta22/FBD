using System;
using System.Data;
using System.Data.SqlClient;
using System.Drawing;
using System.Linq;
using System.Windows.Forms;
using static GestaoPrisional.BaseDados;
using static GestaoPrisional.FormularioDados;

namespace GestaoPrisional
{
    internal sealed partial class JanelaPrincipal
    {
        private const string OpcoesPresos = @"SELECT idPreso,
            CONCAT(numRecluso, N' — ', nome) AS descricao
            FROM Prisao.vw_Presos ORDER BY numRecluso;";
        private const string OpcoesVisitantes = @"SELECT v.idPessoa AS idVisitante, pe.nome AS descricao
            FROM Prisao.Visitante AS v JOIN Prisao.Pessoa AS pe ON pe.idPessoa = v.idPessoa
            ORDER BY pe.nome;";
        private const string OpcoesGuardas = @"SELECT g.idPessoa AS idGuarda, pe.nome AS descricao
            FROM Prisao.Guarda AS g JOIN Prisao.Pessoa AS pe ON pe.idPessoa = g.idPessoa
            ORDER BY pe.nome;";
        private const string OpcoesCrimes = @"SELECT codCrime, CONCAT(codCrime, N' — ', designacao) AS descricao
            FROM Prisao.Crime ORDER BY designacao;";

        private static DataRow LinhaSelecionada(DataGridView grelha)
        {
            var linha = grelha.CurrentRow?.DataBoundItem as DataRowView;
            if (linha == null)
                throw new InvalidOperationException("Seleciona primeiro uma linha na lista.");
            return linha.Row;
        }

        private void Guardar(FormularioDados formulario, string procedure, Func<SqlParameter[]> parametros,
                             string operacaoHistorico = null)
        {
            formulario.AoConfirmar(() =>
            {
                var valores = parametros();
                bd.Executar("Prisao." + procedure, valores);
                RegistarNoHistorico(operacaoHistorico ?? procedure, valores);
            });
            if (formulario.ShowDialog(this) != DialogResult.OK) return;
            AtualizarAposGuardar();
        }

        private void RegistarNoHistorico(string operacao, SqlParameter[] valores)
        {
            try
            {
                HistoricoLocal.Registar(operacao, valores);
            }
            catch (Exception erro) when (erro is System.IO.IOException || erro is UnauthorizedAccessException ||
                                         erro is System.Security.SecurityException)
            {
                MessageBox.Show(this, "A alteração ficou guardada na p1g7. Falhou a escrita no histórico local."
                    + Environment.NewLine + erro.Message, Text, MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
        }

        private void AtualizarAposGuardar()
        {
            try
            {
                Atualizar();
                estado.Text = "Alteração guardada. " + estado.Text;
            }
            catch (Exception erro)
            {
                estado.Text = "Alteração guardada. A atualização da lista falhou.";
                MessageBox.Show(this, estado.Text + Environment.NewLine + MensagensErro.Texto(erro), Text,
                    MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
        }

        private DataTable CelasDisponiveis(int? preso = null)
        {
            return bd.Consultar(@"SELECT c.idBloco, c.numCela,
                CONCAT(c.nomeBloco, N' — Cela ', c.numCela, N' (vagas: ', c.lugaresLivres, N')') AS descricao
                FROM Prisao.vw_CelasDisponiveis AS c
                WHERE NOT EXISTS (SELECT 1 FROM Prisao.vw_OcupacoesAtuais AS o
                    WHERE o.idPreso = @preso AND o.idBloco = c.idBloco AND o.numCela = c.numCela)
                ORDER BY c.nomeBloco, c.numCela;", Parametro("@preso", SqlDbType.Int, preso));
        }

        private void AdicionarCela()
        {
            using (var form = new FormularioDados("Adicionar cela"))
            {
                var bloco = form.Escolher("Bloco", bd.Consultar(@"
                    SELECT b.idBloco, b.nome AS descricao, COALESCE(MAX(c.numero), 0) + 1 AS proximo
                    FROM Prisao.Bloco AS b
                    LEFT JOIN Prisao.Cela AS c ON c.idBloco = b.idBloco
                    GROUP BY b.idBloco, b.nome ORDER BY b.nome;"));
                var numero = form.Numero("N.º da cela", 1, short.MaxValue, 1);
                var capacidade = form.Numero("Capacidade", 1, 2, 1);
                var tipo = form.Escolher("Tipo", "individual", "partilhada", "isolamento");

                // Sugerir o número seguinte no bloco, deixando o utilizador escolher outro.
                Action sugerirNumero = () =>
                {
                    int proximo = (int)Opcao(bloco)["proximo"];
                    numero.Value = proximo <= short.MaxValue ? proximo : 1;
                };
                form.Shown += (s, e) => sugerirNumero();
                bloco.SelectionChangeCommitted += (s, e) => sugerirNumero();

                Guardar(form, "AdicionarCela", () => new[]
                {
                    Parametro("@idBloco", SqlDbType.Int, Opcao(bloco)["idBloco"]),
                    Parametro("@numero", SqlDbType.SmallInt, (short)numero.Value),
                    Parametro("@capacidade", SqlDbType.TinyInt, (byte)capacidade.Value),
                    Parametro("@tipo", SqlDbType.VarChar, tipo.Text, 20)
                });
            }
        }

        private void RegistarPreso()
        {
            var opcoes = CelasDisponiveis();
            using (var form = new FormularioDados("Registar preso"))
            {
                var pessoa = new CamposPessoa(form);
                var numero = form.Texto("N.º de recluso", 10);
                var estadoPreso = form.Escolher("Estado", "preventivo", "condenado");
                var nivel = form.Numero("Perigosidade", 1, 5, 1);
                var cela = form.Escolher("Cela", opcoes);
                var entrada = form.Data("Data de entrada", DateTime.Today);
                Guardar(form, "RegistarPreso", () => pessoa.Parametros().Concat(new[]
                {
                    Parametro("@numRecluso", SqlDbType.VarChar, Obrigatorio(numero, "N.º de recluso"), 10),
                    Parametro("@estado", SqlDbType.VarChar, estadoPreso.Text, 12),
                    Parametro("@nivelPerigosidade", SqlDbType.TinyInt, (byte)nivel.Value),
                    Parametro("@idBloco", SqlDbType.Int, Opcao(cela)["idBloco"]),
                    Parametro("@numCela", SqlDbType.SmallInt, Opcao(cela)["numCela"]),
                    Parametro("@dataEntrada", SqlDbType.Date, entrada.Value.Date)
                }).ToArray());
            }
        }

        private void TransferirPreso()
        {
            var preso = LinhaSelecionada(presos);
            int idPreso = (int)preso["ID"];
            using (var form = new FormularioDados("Transferir " + preso["Nome"]))
            {
                var destino = form.Escolher("Cela de destino", CelasDisponiveis(idPreso));
                var data = form.Data("Data de transferência", DateTime.Today);
                Guardar(form, "TransferirPreso", () => new[]
                {
                    Parametro("@idPreso", SqlDbType.Int, idPreso),
                    Parametro("@idBlocoDestino", SqlDbType.Int, Opcao(destino)["idBloco"]),
                    Parametro("@numCelaDestino", SqlDbType.SmallInt, Opcao(destino)["numCela"]),
                    Parametro("@dataTransferencia", SqlDbType.Date, data.Value.Date)
                });
            }
        }

        private void Historico()
        {
            DataRow preso = LinhaSelecionada(presos);
            var dados = bd.Consultar(@"SELECT b.nome AS Bloco, o.numCela AS Cela,
                o.dataInicio AS Início, o.dataFim AS Fim
                FROM Prisao.Ocupacao AS o JOIN Prisao.Bloco AS b ON b.idBloco = o.idBloco
                WHERE o.idPreso = @idPreso ORDER BY o.dataInicio DESC;",
                Parametro("@idPreso", SqlDbType.Int, preso["ID"]));
            using (var janela = new Form
            {
                Text = "Histórico de ocupações · " + preso["Nome"],
                ClientSize = new Size(640, 330), StartPosition = FormStartPosition.CenterParent,
                Font = SystemFonts.MessageBoxFont, MinimizeBox = false, MaximizeBox = false,
                ShowInTaskbar = false
            })
            {
                var grelha = Grelha();
                janela.Controls.Add(grelha);
                janela.Shown += (s, e) => Apresentar(grelha, dados);
                janela.ShowDialog(this);
            }
        }

        private void RemoverPreso()
        {
            DataRow preso = LinhaSelecionada(presos);
            string aviso = "Apagar definitivamente " + preso["Nome"] + " (" + preso["N.º recluso"] +
                ") da p1g7? Serão apagados a ficha pessoal, os contactos, as ocupações de cela, " +
                "as visitas, as autorizações e as condenações deste preso.";
            if (MessageBox.Show(this, aviso, "Remover preso", MessageBoxButtons.YesNo,
                MessageBoxIcon.Warning, MessageBoxDefaultButton.Button2) != DialogResult.Yes) return;

            var valores = new[] {
                Parametro("@idPreso", SqlDbType.Int, preso["ID"]),
                Parametro("@numRecluso", SqlDbType.VarChar, preso["N.º recluso"], 10)
            };
            bd.Executar("Prisao.RemoverPreso", valores);
            RegistarNoHistorico("RemoverPreso", valores);
            AtualizarAposGuardar();
        }

        private void RegistarFuncionario(bool guarda)
        {
            using (var form = new FormularioDados(guarda ? "Registar guarda" : "Registar funcionário"))
            {
                var pessoa = new CamposPessoa(form);
                var numero = form.Numero("N.º de funcionário", 1, int.MaxValue, 1);
                var admissao = form.Data("Data de admissão", DateTime.Today);
                var campo = guarda ? form.Texto("Patente", 30) : form.Texto("Cargo", 50, "Consultor");
                Guardar(form, "RegistarFuncionario", () =>
                {
                    string cargo = guarda ? "Guarda" : Obrigatorio(campo, "Cargo");
                    if (!guarda && cargo.Equals("Guarda", StringComparison.OrdinalIgnoreCase))
                        throw new ArgumentException("Para indicar a patente, usa o botão Registar guarda.");
                    return pessoa.Parametros().Concat(new[] {
                        Parametro("@numFuncionario", SqlDbType.Int, (int)numero.Value),
                        Parametro("@dataAdmissao", SqlDbType.Date, admissao.Value.Date),
                        Parametro("@cargo", SqlDbType.NVarChar, cargo, 50),
                        Parametro("@patente", SqlDbType.NVarChar, guarda ? Obrigatorio(campo, "Patente") : null, 30)
                    }).ToArray();
                }, guarda ? "RegistarGuarda" : "RegistarFuncionario");
            }
        }

        private void RegistarVisitante()
        {
            using (var form = new FormularioDados("Registar visitante"))
            {
                var pessoa = new CamposPessoa(form);
                Guardar(form, "RegistarVisitante", () => pessoa.Parametros().Concat(new[] {
                    new SqlParameter("@idVisitante", SqlDbType.Int) { Direction = ParameterDirection.Output }
                }).ToArray());
            }
        }

        private void AtualizarPessoa()
        {
            DataRow pessoa = LinhaSelecionada(pessoas);
            using (var form = new FormularioDados("Editar dados pessoais"))
            {
                var nome = form.Texto("Nome", 100, Convert.ToString(pessoa["Nome"]));
                var rua = form.Texto("Rua", 150, Convert.ToString(pessoa["Rua"]));
                var codigoPostal = form.Texto("Código postal", 8, Convert.ToString(pessoa["Código postal"]));
                var localidade = form.Texto("Localidade", 60, Convert.ToString(pessoa["Localidade"]));
                Guardar(form, "AtualizarPessoa", () => new[]
                {
                    Parametro("@idPessoa", SqlDbType.Int, pessoa["ID"]),
                    Parametro("@nome", SqlDbType.NVarChar, Obrigatorio(nome, "Nome"), 100),
                    Parametro("@rua", SqlDbType.NVarChar, VazioComoNulo(rua), 150),
                    Parametro("@codPostal", SqlDbType.Char, VazioComoNulo(codigoPostal), 8),
                    Parametro("@localidade", SqlDbType.NVarChar, VazioComoNulo(localidade), 60)
                });
            }
        }

        private void AutorizarVisitante()
        {
            using (var form = new FormularioDados("Autorizar visitante"))
            {
                var preso = form.Escolher("Preso", bd.Consultar(OpcoesPresos));
                var visitante = form.Escolher("Visitante", bd.Consultar(OpcoesVisitantes));
                var parentesco = form.Texto("Relação com o preso", 30);
                Guardar(form, "AutorizarVisitante", () => new[]
                {
                    Parametro("@idPreso", SqlDbType.Int, Opcao(preso)["idPreso"]),
                    Parametro("@idVisitante", SqlDbType.Int, Opcao(visitante)["idVisitante"]),
                    Parametro("@grauParentesco", SqlDbType.VarChar, Obrigatorio(parentesco, "Relação com o preso"), 30)
                });
            }
        }

        private void RegistarVisita()
        {
            using (var form = new FormularioDados("Registar visita"))
            {
                var autorizacao = form.Escolher("Preso e visitante", bd.Consultar(@"
                    SELECT a.idPreso, a.idVisitante, CONCAT(p.numRecluso, N' ', p.nome, N' / ', pe.nome) AS descricao
                    FROM Prisao.Autorizacao AS a JOIN Prisao.vw_Presos AS p ON p.idPreso = a.idPreso
                    JOIN Prisao.Pessoa AS pe ON pe.idPessoa = a.idVisitante ORDER BY p.numRecluso, pe.nome;"));
                var guarda = form.Escolher("Guarda", bd.Consultar(OpcoesGuardas));
                var data = form.Data("Data e hora", DateTime.Now, comHora: true);
                var duracao = form.Numero("Duração (minutos)", 1, 240, 30);
                Guardar(form, "RegistarVisita", () =>
                {
                    DateTime instante = data.Value;
                    return new[]
                    {
                        Parametro("@idPreso", SqlDbType.Int, Opcao(autorizacao)["idPreso"]),
                        Parametro("@idVisitante", SqlDbType.Int, Opcao(autorizacao)["idVisitante"]),
                        Parametro("@idGuarda", SqlDbType.Int, Opcao(guarda)["idGuarda"]),
                        Parametro("@dataHora", SqlDbType.DateTime2,
                            instante.Date.AddHours(instante.Hour).AddMinutes(instante.Minute)),
                        Parametro("@duracaoMin", SqlDbType.SmallInt, (short)duracao.Value)
                    };
                });
            }
        }

        private void RegistarCondenacao()
        {
            using (var form = new FormularioDados("Registar condenação"))
            {
                var preso = form.Escolher("Preso", bd.Consultar(OpcoesPresos));
                var processo = form.Texto("N.º de processo", 30);
                var tribunal = form.Texto("Tribunal", 100);
                var data = form.Data("Data da sentença", DateTime.Today);
                var pena = form.Numero("Pena (meses)", 1, short.MaxValue, 12);
                var crime = form.Escolher("Primeiro crime", bd.Consultar(OpcoesCrimes));
                Guardar(form, "RegistarCondenacao", () => new[]
                {
                    Parametro("@idPreso", SqlDbType.Int, Opcao(preso)["idPreso"]),
                    Parametro("@numProcesso", SqlDbType.VarChar, Obrigatorio(processo, "N.º de processo"), 30),
                    Parametro("@tribunal", SqlDbType.NVarChar, Obrigatorio(tribunal, "Tribunal"), 100),
                    Parametro("@dataSentenca", SqlDbType.Date, data.Value.Date),
                    Parametro("@penaMeses", SqlDbType.SmallInt, (short)pena.Value),
                    Parametro("@codCrime", SqlDbType.VarChar, Opcao(crime)["codCrime"], 10)
                });
            }
        }

        private void AdicionarCrime()
        {
            DataRow condenacao = LinhaSelecionada(condenacoes);
            using (var form = new FormularioDados("Adicionar crime · " + condenacao["Processo"]))
            {
                var crime = form.Escolher("Crime", bd.Consultar(@"SELECT cr.codCrime,
                    CONCAT(cr.codCrime, N' — ', cr.designacao) AS descricao FROM Prisao.Crime AS cr
                    WHERE NOT EXISTS (SELECT 1 FROM Prisao.Condenacao_Crime AS cc
                        WHERE cc.idCondenacao = @id AND cc.codCrime = cr.codCrime)
                    ORDER BY cr.designacao;", Parametro("@id", SqlDbType.Int, condenacao["ID"])));
                Guardar(form, "AdicionarCrime", () => new[]
                {
                    Parametro("@idCondenacao", SqlDbType.Int, condenacao["ID"]),
                    Parametro("@codCrime", SqlDbType.VarChar, Opcao(crime)["codCrime"], 10)
                });
            }
        }

        // O turno é uma entidade: primeiro cria-se o turno, depois destacam-se os guardas para ele.
        private void CriarTurno()
        {
            using (var form = new FormularioDados("Criar turno"))
            {
                var dia = form.Data("Dia", DateTime.Today);
                var inicio = form.Hora("Hora de início", 8, 0);
                var fim = form.Hora("Hora de fim", 16, 0);
                Guardar(form, "CriarTurno", () => new[]
                {
                    Parametro("@data", SqlDbType.Date, dia.Value.Date),
                    Parametro("@horaInicio", SqlDbType.Time, HoraDe(inicio)),
                    Parametro("@horaFim", SqlDbType.Time, HoraDe(fim))
                });
            }
        }

        private void DestacarGuarda()
        {
            using (var form = new FormularioDados("Destacar guarda"))
            {
                var guarda = form.Escolher("Guarda", bd.Consultar(OpcoesGuardas));
                var bloco = form.Escolher("Bloco", bd.Consultar(
                    "SELECT idBloco, nome AS descricao FROM Prisao.Bloco ORDER BY nome;"));
                // Se o turno que queres não aparecer, cria-o primeiro com o botão "Criar turno".
                var turno = form.Escolher("Turno", bd.Consultar(@"SELECT idTurno,
                    CONCAT(CONVERT(CHAR(10), data, 103), N' · ', CONVERT(CHAR(5), horaInicio, 108),
                           N'–', CONVERT(CHAR(5), horaFim, 108)) AS descricao
                    FROM Prisao.Turno ORDER BY data DESC, horaInicio;"));
                Guardar(form, "DestacarGuarda", () => new[]
                {
                    Parametro("@idGuarda", SqlDbType.Int, Opcao(guarda)["idGuarda"]),
                    Parametro("@idBloco", SqlDbType.Int, Opcao(bloco)["idBloco"]),
                    Parametro("@idTurno", SqlDbType.Int, Opcao(turno)["idTurno"])
                });
            }
        }

        private sealed class CamposPessoa
        {
            private readonly TextBox nif, nome, rua, codigoPostal, localidade, contacto;
            private readonly DateTimePicker nascimento;

            public CamposPessoa(FormularioDados form)
            {
                nif = form.Texto("NIF", 9);
                nome = form.Texto("Nome", 100);
                nascimento = form.Data("Data de nascimento", DateTime.Today.AddYears(-18));
                rua = form.Texto("Rua", 150);
                codigoPostal = form.Texto("Código postal", 8);
                localidade = form.Texto("Localidade", 60);
                contacto = form.Texto("Contacto", 100);
            }

            public SqlParameter[] Parametros()
            {
                string numeroFiscal = Obrigatorio(nif, "NIF");
                if (numeroFiscal.Length != 9 || numeroFiscal.Any(digito => digito < '0' || digito > '9'))
                    throw new ArgumentException("O NIF tem de ter 9 dígitos.");
                return new[]
                {
                    Parametro("@NIF", SqlDbType.Char, numeroFiscal, 9),
                    Parametro("@nome", SqlDbType.NVarChar, Obrigatorio(nome, "Nome"), 100),
                    Parametro("@dataNascimento", SqlDbType.Date, nascimento.Value.Date),
                    Parametro("@rua", SqlDbType.NVarChar, VazioComoNulo(rua), 150),
                    Parametro("@codPostal", SqlDbType.Char, VazioComoNulo(codigoPostal), 8),
                    Parametro("@localidade", SqlDbType.NVarChar, VazioComoNulo(localidade), 60),
                    Parametro("@contacto", SqlDbType.VarChar, VazioComoNulo(contacto), 100)
                };
            }
        }
    }
}
