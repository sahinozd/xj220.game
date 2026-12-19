// Extracts files from the Jaguar XJ220 (SKID ROW) disks: a custom file table at block 12,
// files stored as chains of 512-byte sectors: [next track u16][next sector u16][508 data bytes];
// next track 0xFFFF = last sector, then the second word is the byte count used in it.
// usage: adftool <disk.adf> <outdir>
using System.Text;

var img = File.ReadAllBytes(args[0]);
var outDir = args[1];
Directory.CreateDirectory(outDir);
int W(int p) => img[p] << 8 | img[p + 1];
var used = new bool[1760];

for (int e = 0; e < 200; e++)
{
    int o = 0x1800 + e * 32;
    if (img[o] == 0) { if (img[o + 1] == 0) break; continue; }   // deleted entry
    if (img[o] < 0x20 || img[o] > 0x7e) break;
    string name = Encoding.Latin1.GetString(img, o, 16).TrimEnd('\0');
    int flag = img[o + 16];
    int len = img[o + 17] << 16 | img[o + 18] << 8 | img[o + 19];
    int t = W(o + 20), s = W(o + 22);
    var data = new List<byte>();
    var seen = new HashSet<int>();
    string err = "";
    while (true)
    {
        int blk = t * 11 + s;
        if (blk < 0 || blk >= 1760 || !seen.Add(blk)) { err = $" BAD CHAIN at t={t} s={s}"; break; }
        int p = blk * 512;
        int nt = W(p), ns = W(p + 2);
        if (nt == 0xFFFF) { for (int i = 0; i < Math.Min(ns, 508); i++) data.Add(img[p + 4 + i]); break; }
        for (int i = 0; i < 508; i++) data.Add(img[p + 4 + i]);
        t = nt; s = ns;
    }
    // the last sector's count word is one short of the table's size: trust the table
    while (data.Count < len) data.Add(0);
    foreach (var u in seen) used[u] = true;
    var bytes = data.Take(len).ToArray();
    File.WriteAllBytes(Path.Combine(outDir, name), bytes);
    string note = "";
    if (flag == 0x80)
    {
        var (un, msg) = BK.Unpack(bytes);
        note = msg;
        if (un != null) File.WriteAllBytes(Path.Combine(outDir, name + ".un"), un);
    }
    Console.WriteLine($"{name,-14} flag={flag:X2} size={len,7}{err}  {note}");
}
var sb = new StringBuilder("UNUSED blocks: ");
for (int i = 0; i < 1760; i++) if (!used[i] && img.Skip(i * 512).Take(512).Any(x => x != 0)) sb.Append(i).Append(' ');
Console.WriteLine(sb);

static class BK
{
    // ByteKiller-style: longs read backwards from the end; last long = unpacked size, the one before = first bit buffer
    public static (byte[]?, string) Unpack(byte[] f)
    {
        if (f.Length % 4 != 0 || f.Length < 8) return (null, "not long-aligned");
        int ip = f.Length;
        uint RL() { ip -= 4; return (uint)(f[ip] << 24 | f[ip + 1] << 16 | f[ip + 2] << 8 | f[ip + 3]); }
        uint outLen = RL();
        if (outLen == 0 || outLen > 2_000_000) return (null, $"odd size {outLen}");
        uint buf = RL();
        const int PAD = 1 << 20;                       // headroom: the stored size leaves out the first few bytes
        int end = (int)outLen + PAD;
        var dst = new byte[end];
        int op = end;
        bool under = false;
        int Bit()
        {
            int c = (int)(buf & 1); buf >>= 1;
            if (buf == 0)
            {
                if (ip < 4) { under = true; return 0; }
                uint n = RL(); c = (int)(n & 1); buf = (n >> 1) | 0x80000000u;
            }
            return c;
        }
        bool Empty() => ip < 4 && buf <= 1;
        int Bits(int n) { int v = 0; for (int i = 0; i < n; i++) v = v << 1 | Bit(); return v; }
        bool Copy(int dist, int cnt) { for (int i = 0; i < cnt; i++) { if (op <= 0) return false; op--; if (op + dist >= end) return false; dst[op] = dst[op + dist]; } return true; }
        bool Lit(int cnt) { for (int i = 0; i < cnt; i++) { if (op <= 0) return false; dst[--op] = (byte)Bits(8); } return true; }
        // transcribed from the decoder in boot.prg (offset 5084); runs until the input is used up
        while (!Empty())
        {
            int d2 = Bits(3);
            if (d2 != 0)
            {
                if (d2 == 7)
                {
                    if (Bit() == 0) d2 = Bits(4) + 7;
                    else { d2 = Bits(10); if (d2 == 0) d2 = Bits(18); }
                }
                if (!Lit(d2)) return (null, $"FAILED (literals) at out={end - op} in={ip}");
            }
            if (Empty()) break;
            int cnt, nb;
            int k = Bits(2);
            if (k == 0) { cnt = 2; nb = 8; }
            else if (k == 1) { cnt = 3; nb = Bit() == 1 ? 8 : 14; }
            else
            {
                if (k == 2) cnt = 4;
                else { int m = Bits(2); cnt = m == 3 ? Bits(8) : m == 2 ? Bits(2) + 7 : m + 5; }
                nb = Bit() == 0 ? 16 : (Bit() == 1 ? 8 : 12);
            }
            int dist = Bits(nb);
            if (!Copy(dist, cnt)) return (null, $"FAILED (copy {cnt}@{dist}) at out={end - op} in={ip}");
        }
        var res = dst[op..end];
        return (res, $"-> {res.Length} bytes (stored {outLen}, +{res.Length - outLen}){(under ? " UNDERRUN" : "")}");
    }
}
