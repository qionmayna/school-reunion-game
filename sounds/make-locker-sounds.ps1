# Makes our own locker sound effects (no Toolbox, no downloads).
# Run:  powershell -ExecutionPolicy Bypass -File make-locker-sounds.ps1
# Writes locker_open.wav, locker_close.wav, locker_rattle.wav next to this file.

$code = @"
using System;
using System.IO;

public static class LockerSounds {
    const int SR = 44100;
    static Random rng = new Random(7);

    // simple band-pass filter (a "ringing" metal panel resonance)
    static double[] Band(double[] x, double f, double q) {
        double w = 2 * Math.PI * f / SR, a = Math.Sin(w) / (2 * q), c = Math.Cos(w);
        double b0 = a, b2 = -a, a0 = 1 + a, a1 = -2 * c, a2 = 1 - a;
        double[] y = new double[x.Length];
        double x1 = 0, x2 = 0, y1 = 0, y2 = 0;
        for (int i = 0; i < x.Length; i++) {
            double v = (b0 * x[i] + b2 * x2 - a1 * y1 - a2 * y2) / a0;
            x2 = x1; x1 = x[i]; y2 = y1; y1 = v; y[i] = v;
        }
        return y;
    }

    static void Add(double[] dst, double[] src, double gain, int offset) {
        for (int i = 0; i < src.Length && i + offset < dst.Length; i++) dst[i + offset] += src[i] * gain;
    }

    // a metal hit: several out-of-tune partials that fade at different speeds
    static double[] Clank(double seconds, double[] freqs, double[] amps, double[] decays) {
        int n = (int)(seconds * SR);
        double[] y = new double[n];
        for (int k = 0; k < freqs.Length; k++) {
            double ph = rng.NextDouble() * 6.28;
            for (int i = 0; i < n; i++) {
                double t = (double)i / SR;
                y[i] += amps[k] * Math.Sin(2 * Math.PI * freqs[k] * t + ph) * Math.Exp(-t / decays[k]);
            }
        }
        // short noisy "tick" at the start of the hit
        for (int i = 0; i < SR * 0.006 && i < n; i++) y[i] += (rng.NextDouble() * 2 - 1) * 0.6 * Math.Exp(-i / (SR * 0.0015));
        return y;
    }

    static double[] Latch(double gain) {
        int n = (int)(0.03 * SR);
        double[] x = new double[n];
        for (int i = 0; i < n; i++) x[i] = (rng.NextDouble() * 2 - 1) * Math.Exp(-i / (SR * 0.003));
        double[] y = Band(x, 3200, 4);
        Add(y, Band(x, 5200, 6), 0.6, 0);
        for (int i = 0; i < n; i++) y[i] *= gain;
        return y;
    }

    static void Save(string path, double[] y) {
        double peak = 1e-9;
        foreach (double v in y) peak = Math.Max(peak, Math.Abs(v));
        // tiny fade in/out so there is no pop
        int fade = SR / 200;
        for (int i = 0; i < fade && i < y.Length; i++) { y[i] *= (double)i / fade; y[y.Length - 1 - i] *= (double)i / fade; }
        using (var w = new BinaryWriter(File.Create(path))) {
            int bytes = y.Length * 2;
            w.Write("RIFF".ToCharArray()); w.Write(36 + bytes); w.Write("WAVE".ToCharArray());
            w.Write("fmt ".ToCharArray()); w.Write(16); w.Write((short)1); w.Write((short)1);
            w.Write(SR); w.Write(SR * 2); w.Write((short)2); w.Write((short)16);
            w.Write("data".ToCharArray()); w.Write(bytes);
            foreach (double v in y) w.Write((short)Math.Round(v / peak * 0.89 * 32767));
        }
    }

    public static void Open(string path) {
        double len = 0.85;
        int n = (int)(len * SR);
        double[] y = new double[n];
        Add(y, Latch(1.0), 1.0, 0);
        // creaky hinge: a stick-slip buzz whose speed wobbles, ringing through the metal door
        double[] ex = new double[n];
        double phase = 0;
        int start = (int)(0.05 * SR);
        for (int i = start; i < n; i++) {
            double t = (double)(i - start) / SR;
            double f = 95 + 45 * Math.Sin(2 * Math.PI * 1.6 * t) + 25 * t + (rng.NextDouble() - 0.5) * 18;
            phase += f / SR;
            if (phase >= 1) { phase -= 1; ex[i] = 0.6 + rng.NextDouble() * 0.5; }
        }
        double[] creak = Band(ex, 640, 14);
        Add(creak, Band(ex, 1350, 16), 0.8, 0);
        Add(creak, Band(ex, 2550, 12), 0.45, 0);
        Add(creak, Band(ex, 330, 8), 0.35, 0);
        for (int i = 0; i < n; i++) {
            double t = (double)i / SR;
            double env = Math.Min(1, Math.Max(0, (t - 0.05) / 0.08)) * Math.Min(1, Math.Max(0, (len - t) / 0.25));
            y[i] += creak[i] * env * 7.0;
        }
        Save(path, y);
    }

    public static void Close(string path) {
        double len = 1.0;
        int n = (int)(len * SR);
        double[] y = new double[n];
        // the door slams: low thump + clangy metal
        for (int i = 0; i < (int)(0.12 * SR); i++) {
            double t = (double)i / SR;
            y[i] += 0.9 * Math.Sin(2 * Math.PI * 68 * t) * Math.Exp(-t / 0.035);
        }
        Add(y, Clank(0.95, new double[] { 182, 417, 688, 1127, 1813, 2690, 3720 },
                           new double[] { 0.55, 0.5, 0.42, 0.33, 0.25, 0.16, 0.1 },
                           new double[] { 0.28, 0.22, 0.17, 0.12, 0.09, 0.06, 0.04 }), 1.0, 0);
        // the latch catches a moment later
        Add(y, Latch(0.7), 0.8, (int)(0.07 * SR));
        Add(y, Clank(0.3, new double[] { 905, 1560, 2470 }, new double[] { 0.2, 0.15, 0.1 }, new double[] { 0.05, 0.04, 0.03 }), 0.6, (int)(0.075 * SR));
        Save(path, y);
    }

    public static void Rattle(string path) {
        double len = 0.5;
        int n = (int)(len * SR);
        double[] y = new double[n];
        double[] times = { 0.0, 0.065, 0.12, 0.19, 0.25, 0.32 };
        for (int k = 0; k < times.Length; k++) {
            double g = 1.0 - k * 0.13;
            double sh = 1 + (rng.NextDouble() - 0.5) * 0.06;
            Add(y, Clank(0.15, new double[] { 610 * sh, 1240 * sh, 1980 * sh, 3050 * sh },
                               new double[] { 0.4, 0.35, 0.25, 0.15 },
                               new double[] { 0.04, 0.03, 0.025, 0.018 }), g, (int)(times[k] * SR));
        }
        Save(path, y);
    }
}
"@
Add-Type -TypeDefinition $code
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
[LockerSounds]::Open((Join-Path $here "locker_open.wav"))
[LockerSounds]::Close((Join-Path $here "locker_close.wav"))
[LockerSounds]::Rattle((Join-Path $here "locker_rattle.wav"))
Get-ChildItem $here -Filter *.wav | Select-Object Name, Length
