namespace UMM.UI;

// The example is optional. Keep a visible placeholder until the user supplies a screenshot.
internal sealed class CalibrationGuide : TableLayoutPanel
{
    private readonly PictureBox _picture = new() { Dock = DockStyle.Fill, SizeMode = PictureBoxSizeMode.Zoom };

    public CalibrationGuide(string rootDirectory, string exampleName, Label instructions, Color background, Color foreground)
    {
        AutoSize = true;
        Dock = DockStyle.Fill;
        ColumnCount = 2;
        RowCount = 1;
        Margin = new Padding(0, 4, 0, 8);
        ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 165));
        ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        RowStyles.Add(new RowStyle(SizeType.Absolute, 98));

        var frame = new Panel { Dock = DockStyle.Fill, Margin = new Padding(0, 0, 12, 0),
            BackColor = background };
        frame.Controls.Add(_picture);
        var file = Path.Combine(rootDirectory, "Assets", "calibration-examples", exampleName);
        if (File.Exists(file))
        {
            using var loaded = System.Drawing.Image.FromFile(file);
            _picture.Image = new Bitmap(loaded); // Release the file so it can be replaced later.
        }
        else
        {
            frame.Controls.Add(new Label {
                Dock = DockStyle.Fill,
                Text = $"Example image\n{exampleName}",
                TextAlign = ContentAlignment.MiddleCenter,
                ForeColor = foreground,
                BackColor = background,
                Font = new Font("Segoe UI", 8, FontStyle.Regular)
            });
        }

        instructions.Dock = DockStyle.Fill;
        instructions.TextAlign = ContentAlignment.MiddleLeft;
        instructions.Margin = System.Windows.Forms.Padding.Empty;
        Controls.Add(frame, 0, 0);
        Controls.Add(instructions, 1, 0);
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing) _picture.Image?.Dispose();
        base.Dispose(disposing);
    }
}
