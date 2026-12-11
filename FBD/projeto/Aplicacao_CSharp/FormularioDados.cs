using System;
using System.Data;
using System.Drawing;
using System.Windows.Forms;

namespace GestaoPrisional
{
    // Os formulários de registo reutilizam os mesmos campos e botões.
    internal sealed class FormularioDados : Form
    {
        private readonly TableLayoutPanel campos = new TableLayoutPanel();
        private readonly Button confirmar = new Button { AutoSize = true };
        private readonly Button cancelar = new Button { Text = "Cancelar", AutoSize = true };

        public FormularioDados(string titulo, string acao = "Guardar")
        {
            Text = titulo;
            Font = SystemFonts.MessageBoxFont;
            StartPosition = FormStartPosition.CenterParent;
            MinimizeBox = false;
            MaximizeBox = false;
            ShowInTaskbar = false;
            AutoSize = true;
            AutoSizeMode = AutoSizeMode.GrowAndShrink;
            FormBorderStyle = FormBorderStyle.FixedDialog;

            var corpo = new TableLayoutPanel
            {
                AutoSize = true, Dock = DockStyle.Fill, ColumnCount = 1, Padding = new Padding(14)
            };
            campos.AutoSize = true;
            campos.ColumnCount = 2;
            campos.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            campos.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 335));
            corpo.Controls.Add(campos);

            var botoes = new FlowLayoutPanel
            {
                AutoSize = true, Dock = DockStyle.Fill, FlowDirection = FlowDirection.RightToLeft
            };
            confirmar.Text = acao;
            cancelar.DialogResult = DialogResult.Cancel;
            botoes.Controls.Add(cancelar);
            botoes.Controls.Add(confirmar);
            corpo.Controls.Add(botoes);
            Controls.Add(corpo);
            AcceptButton = confirmar;
            CancelButton = cancelar;
        }

        private void Adicionar(string rotulo, Control controlo)
        {
            int linha = campos.RowCount++;
            campos.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            campos.Controls.Add(new Label
            {
                Text = rotulo, AutoSize = true, Anchor = AnchorStyles.Left,
                Margin = new Padding(3, 5, 14, 5)
            }, 0, linha);
            controlo.Anchor = AnchorStyles.Left | AnchorStyles.Right;
            controlo.Margin = new Padding(3, 5, 3, 5);
            campos.Controls.Add(controlo, 1, linha);
        }

        public TextBox Texto(string rotulo, int maximo, string valor = "")
        {
            var caixa = new TextBox { MaxLength = maximo, Text = valor };
            Adicionar(rotulo, caixa);
            return caixa;
        }

        public DateTimePicker Data(string rotulo, DateTime valor, bool comHora = false)
        {
            var seletor = new DateTimePicker
            {
                Format = DateTimePickerFormat.Custom,
                CustomFormat = comHora ? "dd/MM/yyyy HH:mm" : "dd/MM/yyyy",
                Value = valor
            };
            Adicionar(rotulo, seletor);
            return seletor;
        }

        public DateTimePicker Hora(string rotulo, int horas, int minutos)
        {
            var seletor = new DateTimePicker
            {
                Format = DateTimePickerFormat.Custom,
                CustomFormat = "HH:mm",
                ShowUpDown = true,
                Value = DateTime.Today.AddHours(horas).AddMinutes(minutos)
            };
            Adicionar(rotulo, seletor);
            return seletor;
        }

        // Só a hora e os minutos de um seletor de horas (para parâmetros TIME).
        public static TimeSpan HoraDe(DateTimePicker seletor)
        {
            return new TimeSpan(seletor.Value.Hour, seletor.Value.Minute, 0);
        }

        public NumericUpDown Numero(string rotulo, int minimo, int maximo, int valor)
        {
            var seletor = new NumericUpDown { Minimum = minimo, Maximum = maximo, Value = valor };
            Adicionar(rotulo, seletor);
            return seletor;
        }

        public ComboBox Escolher(string rotulo, DataTable dados)
        {
            if (dados.Rows.Count == 0)
                throw new InvalidOperationException("Não há opções disponíveis para «" + rotulo + "».");
            var lista = new ComboBox
            {
                DropDownStyle = ComboBoxStyle.DropDownList,
                DisplayMember = "descricao",
                DataSource = dados,
                DropDownWidth = 370
            };
            Adicionar(rotulo, lista);
            return lista;
        }

        public ComboBox Escolher(string rotulo, params string[] opcoes)
        {
            var lista = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList };
            lista.Items.AddRange(opcoes);
            lista.SelectedIndex = 0;
            Adicionar(rotulo, lista);
            return lista;
        }

        public static DataRow Opcao(ComboBox lista)
        {
            return ((DataRowView)lista.SelectedItem).Row;
        }

        public static string Obrigatorio(TextBox caixa, string rotulo)
        {
            string valor = caixa.Text.Trim();
            if (valor.Length == 0)
                throw new ArgumentException("Preenche o campo «" + rotulo + "».");
            return valor;
        }

        public static string VazioComoNulo(TextBox caixa)
        {
            string valor = caixa.Text.Trim();
            return valor.Length == 0 ? null : valor;
        }

        public void AoConfirmar(Action acao)
        {
            confirmar.Click += (s, e) =>
            {
                UseWaitCursor = true;
                try
                {
                    acao();
                    DialogResult = DialogResult.OK;
                }
                catch (Exception erro)
                {
                    // O formulário fica aberto para corrigir os dados e tentar outra vez.
                    MessageBox.Show(this, MensagensErro.Texto(erro), Text, MessageBoxButtons.OK, MessageBoxIcon.Warning);
                }
                finally
                {
                    UseWaitCursor = false;
                }
            };
        }
    }
}
