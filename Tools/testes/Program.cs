// Testes das regras de movimento, sem precisar da Unity. Uso: dotnet run --project Tools/testes
using System;
using SilentAge;
int falhas = 0; var c = new ConfigMovimento();
void Ok(string n, bool v, string d = "") { Console.WriteLine($"{(v ? "ok   " : "FALHA")} {n} {d}"); if (!v) falhas++; }

foreach (float fps in new[] { 30f, 60f, 144f })
{
    float dt = 1 / fps; string f = $"@{fps}";
    // mundo minimo: chao em y=0
    (Locomocao l, float y, float dist, int passos, float maxY, float impacto) Rodar(float seg, Func<float, (float dz, bool correr, bool agachar, bool saltar)> cmd, Func<float, bool>? teto = null, Locomocao? l0 = null)
    {
        var l = l0 ?? new Locomocao(c); float y = 0, dist = 0, max = 0, imp = 0; int p = 0; bool chao = true;
        for (float t = 0; t < seg - dt / 2; t += dt)
        {
            var k = cmd(t); float dy = l.Atualizar(dt, 0, k.dz, k.correr, k.agachar, k.saltar, chao, teto == null || !teto(t));
            y += dy; chao = y <= 0; if (chao) y = 0; dist += l.VelZ * dt; max = Math.Max(max, y); imp = Math.Max(imp, l.Impacto); if (l.DeuPasso) p++;
        }
        return (l, y, dist, p, max, imp);
    }
    var r = Rodar(10, t => (1, false, false, false)); Ok("andar 10 s " + f, Math.Abs(r.dist - 19) < .4, $"{r.dist:0.0} m, {r.passos} passos"); Ok("  um passo a cada 0,8 m", Math.Abs(r.passos - r.dist / .8) <= 1);
    r = Rodar(5, t => (1, true, false, false)); Ok("correr 5 s " + f, Math.Abs(r.dist - 23.2) < .5, $"{r.dist:0.0} m, folego {r.l.Folego:0.00}"); Ok("  correr e ouvido a 14 m", r.l.SomDoPasso == c.somCorrer);
    r = Rodar(9.5f, t => (1, true, false, false)); Ok("folego acaba e volta a andar " + f, r.l.Cansado && !r.l.Correndo);
    r = Rodar(4, t => (0, false, false, false), null, r.l); Ok("  descansa e corre de novo", !r.l.Cansado && r.l.Folego > .5);
    r = Rodar(2, t => (0, false, false, t >= .5f && t < .5f + dt)); Ok("pulo " + f, Math.Abs(r.maxY - .75f) < .03 && r.y == 0, $"altura {r.maxY:0.000}, impacto {r.impacto:0.0}, som {Locomocao.SomDaQueda(r.impacto):0.0} m");
    r = Rodar(1.0f, t => (0, false, true, t > .3f)); Ok("nao pula agachado " + f, r.maxY == 0);
    r = Rodar(3, t => (1, false, t < 1, false), t => t < 2); Ok("nao levanta sob teto baixo " + f, !r.l.Agachado && r.dist < 1.1f * 2 + 1.9f + .1f && r.dist > 3.5f, $"{r.dist:0.0} m");
    // beirada: pula ate 0,1 s depois de sair, nao depois disso
    foreach (var (atraso, espera) in new[] { (.06f, true), (.25f, false) })
    {
        var l = new Locomocao(c); bool pulou = false; l.Atualizar(dt, 0, 1, false, false, false, true, true);
        for (float t = 0; t < .5f; t += dt) { l.Atualizar(dt, 0, 1, false, false, t >= atraso && t < atraso + dt, false, true); pulou |= l.Pulou; }
        Ok($"pular {atraso:0.00} s depois da beirada {f}", pulou == espera, pulou ? "pula" : "nao pula");
    }
    var a = new Locomocao(c); int n = 0; for (float t = 0; t < 8; t += dt) { a.Atualizar(dt, 0, -1, false, false, false, true, true, -1); if (a.DeuPasso) n++; } Ok("passos andando de costas " + f, n >= 17 && n <= 20, $"{n}");
}
Ok("som: agachado < andar < correr", c.somAgachado < c.somAndar && c.somAndar < c.somCorrer);
Console.WriteLine(falhas == 0 ? "TUDO OK" : $"{falhas} FALHAS"); return falhas;
