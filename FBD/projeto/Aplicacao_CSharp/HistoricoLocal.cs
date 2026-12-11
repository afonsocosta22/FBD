using System;
using System.Data;
using System.Data.SqlClient;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading;

namespace GestaoPrisional
{
    internal static class HistoricoLocal
    {
        private static readonly string pasta = Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "GestaoPrisionalFBD");
        private static readonly string ficheiro = Path.Combine(pasta, "historico.tsv");

        public static void Registar(string operacao, SqlParameter[] valores)
        {
            // Guardamos referências dos registos. O formulário também contém nome, NIF e morada.
            var referencias = valores.Where(p => p.ParameterName.StartsWith("@id", StringComparison.Ordinal)
                || p.ParameterName.StartsWith("@num", StringComparison.Ordinal) || p.ParameterName == "@codCrime"
                || p.ParameterName == "@data" || p.ParameterName == "@horaInicio" || p.ParameterName == "@horaFim")
                .Select(p => p.ParameterName.Substring(1) + "=" + Valor(p.Value));
            string detalhe = string.Join(", ", referencias).Replace('\t', ' ').Replace('\r', ' ').Replace('\n', ' ');
            string linha = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + "\t" + operacao + "\t" + detalhe;
            AcederAoFicheiro(() =>
            {
                Directory.CreateDirectory(pasta);
                File.AppendAllText(ficheiro, linha + Environment.NewLine, Encoding.UTF8);
            });
        }

        // Datas e horas num formato que não depende das definições regionais do Windows.
        private static string Valor(object valor)
        {
            if (valor is DateTime)
                return ((DateTime)valor).ToString("yyyy-MM-dd");
            if (valor is TimeSpan)
                return ((TimeSpan)valor).ToString(@"hh\:mm");
            return Convert.ToString(valor);
        }

        public static DataTable Ler()
        {
            var dados = new DataTable();
            dados.Columns.Add("Data e hora");
            dados.Columns.Add("Operação");
            dados.Columns.Add("Registo");
            AcederAoFicheiro(() =>
            {
                if (!File.Exists(ficheiro)) return;
                var linhas = File.ReadAllLines(ficheiro, Encoding.UTF8);
                for (int i = linhas.Length - 1; i >= 0 && dados.Rows.Count < 200; i--)
                {
                    var campos = linhas[i].Split('\t');
                    if (campos.Length == 3)
                        dados.Rows.Add(campos[0], campos[1], campos[2]);
                }
            });
            return dados;
        }

        // Duas janelas da aplicação podem estar a usar o mesmo histórico.
        private static void AcederAoFicheiro(Action acao)
        {
            using (var acesso = new Mutex(false, @"Local\GestaoPrisionalFBD_Historico"))
            {
                try
                {
                    if (!acesso.WaitOne(TimeSpan.FromSeconds(3)))
                        throw new IOException("O ficheiro de histórico está ocupado.");
                }
                catch (AbandonedMutexException)
                {
                    // A outra janela terminou e esta já recebeu o acesso.
                }

                try { acao(); }
                finally { acesso.ReleaseMutex(); }
            }
        }
    }
}
