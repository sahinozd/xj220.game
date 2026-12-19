// Extracts the 35 original Jaguar XJ220 track layouts from the unpacked game.prg
// usage: trk <game.prg.un> <out.json> <sheet.png>
using System.Drawing;
using System.Text;
using System.Text.Json;

var b = File.ReadAllBytes(args[0]);
int W(int p) => b[p] << 8 | b[p + 1];
var ends = new List<int>();
for (int p = 0; p + 4 <= b.Length; p += 2) if (W(p) == 0xFFFF && W(p + 2) == 0xAAAA) ends.Add(p);
string[] country = { "England", "Egypt", "Switzerland", "USA", "Canada", "Japan", "Australia", "Greece", "Italy", "Germany", "France", "Brazil" };

// track descriptions: "TRACK n : ..." texts in order
var text = Encoding.Latin1.GetString(b);
int d0 = text.IndexOf("TRACK 1 : MILD BRITISH"), stop = text.IndexOf("fr0.cmp", d0);
var descs = System.Text.RegularExpressions.Regex.Split(text[d0..stop], "TRACK [123] : ")
    .Where(s => s.Length > 0)
    .Select(s => System.Text.RegularExpressions.Regex.Replace(System.Text.RegularExpressions.Regex.Replace(s, "[^\\x20-\\x7e]", " "), "\\s+", " ").Trim())
    .ToList();

var tracks = new List<object>();
var shapes = new List<(string name, List<(double x, double z)> pts)>();
for (int k = 1; k < ends.Count; k++)
{
    int blk = ends[k - 1] + 4, p = blk + 88;          // lap records start after 4 empty + 4 start-grid records
    var segs = new List<int[]>();
    while (W(p) != 0xAAAB) { segs.Add(new[] { (int)(sbyte)b[p], (int)(sbyte)b[p + 1], b[p + 2], b[p + 3], b[p + 4], b[p + 5] }); p += 6; }
    var pal = new List<string>();
    for (int q = p + 2; q < p + 2 + 14 * 2; q += 2) pal.Add("#" + W(q).ToString("X3"));
    var sky = new List<string>();
    for (int q = p + 2 + 19 * 2; q < p + 2 + 23 * 2; q += 2) sky.Add("#" + W(q).ToString("X3"));
    int flags = W(p + 2 + 23 * 2);
    tracks.Add(new { id = k, country = country[k / 3], track = k % 3 + 1, desc = k < descs.Count ? descs[k] : "", flags = flags.ToString("X4"), palette = pal, sky, segs });
    double x = 0, z = 0, h = 0; var pts = new List<(double, double)> { (0, 0) };
    foreach (var s in segs) { double dh = s[0] * Math.PI * 2 / 64; h += dh / 2; x += Math.Sin(h); z += Math.Cos(h); h += dh / 2; pts.Add((x, z)); }
    shapes.Add(($"{country[k / 3]} {k % 3 + 1}", pts));
}
File.WriteAllText(args[1], JsonSerializer.Serialize(new { source = "Jaguar XJ220 (Core Design 1992) game.prg", turnUnit = "1/64 of a full circle per segment", tracks }));
Console.WriteLine($"{tracks.Count} tracks, {descs.Count} descriptions");

// contact sheet
const int C = 6, S = 230;
using var bmp = new Bitmap(C * S, (int)Math.Ceiling(shapes.Count / (double)C) * S);
using var g = Graphics.FromImage(bmp);
g.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
g.Clear(Color.FromArgb(24, 26, 30));
using var font = new Font("Segoe UI", 11, FontStyle.Bold);
for (int i = 0; i < shapes.Count; i++)
{
    var (name, pts) = shapes[i];
    double mnx = pts.Min(q => q.x), mxx = pts.Max(q => q.x), mnz = pts.Min(q => q.z), mxz = pts.Max(q => q.z);
    double sc = (S - 50) / Math.Max(mxx - mnx, mxz - mnz);
    int ox = (i % C) * S, oy = (i / C) * S;
    PointF P((double x, double z) q) => new((float)(ox + S / 2 + (q.x - (mnx + mxx) / 2) * sc), (float)(oy + S / 2 + 10 - (q.z - (mnz + mxz) / 2) * sc));
    using var pen = new Pen(Color.FromArgb(235, 235, 240), 4);
    g.DrawLines(pen, pts.Select(P).ToArray());
    var s0 = P(pts[0]); g.FillEllipse(Brushes.OrangeRed, s0.X - 6, s0.Y - 6, 12, 12);
    g.DrawString(name, font, Brushes.Gold, ox + 8, oy + 6);
}
bmp.Save(args[2]);
