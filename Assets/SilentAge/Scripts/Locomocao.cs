using System;

namespace SilentAge
{
    [Serializable]
    public class ConfigMovimento
    {
        public float andar = 1.9f, correr = 4.8f, agachado = 1.1f;          // m/s
        public float aceleracao = 14, aceleracaoNoAr = 4;                   // m/s2
        public float alturaPulo = .75f, gravidade = 16;                     // m, m/s2
        public float folegoCorrida = 9, folegoDescanso = 7, custoPulo = .1f; // segundos ate esvaziar / encher; fracao por pulo
        public float passoAndar = .8f, passoCorrer = 1.55f, passoAgachado = .6f; // metros por passo
        public float somAgachado = 1.5f, somAndar = 6, somCorrer = 14, somPulo = 4; // alcance em metros
    }

    /// <summary>Regras do movimento, sem nada da Unity: da para testar fora do editor.</summary>
    public class Locomocao
    {
        const float Coiote = .1f, Memoria = .12f;   // tolerancia para pular logo depois da beirada / logo antes do chao
        readonly ConfigMovimento c;
        public Locomocao(ConfigMovimento config) { c = config; }

        public float VelX, VelY, VelZ;
        public float Folego { get; private set; } = 1;
        public bool Cansado { get; private set; }
        public bool Agachado { get; private set; }
        public bool Correndo { get; private set; }
        public bool NoChao { get; private set; } = true;
        /// ciclo da passada, 0..1; os pes tocam o chao em 0,25 e 0,75
        public float Fase { get; private set; }

        // acontecimentos deste quadro
        public bool DeuPasso { get; private set; }
        public bool Pulou { get; private set; }
        /// velocidade da queda ao tocar o chao (0 = nao aterrissou agora)
        public float Impacto { get; private set; }

        float foraDoChao, querPular = 99;
        public float Velocidade { get { return (float)Math.Sqrt(VelX * VelX + VelZ * VelZ); } }

        /// <param name="dx">direcao desejada no mundo, comprimento 0..1</param>
        /// <param name="tocandoChao">resultado da fisica no quadro anterior</param>
        /// <param name="podeLevantar">falso quando ha teto baixo sobre a cabeca</param>
        /// <param name="sentido">1 andando para a frente do corpo, -1 de costas</param>
        /// <returns>deslocamento vertical do quadro; o horizontal e VelX/VelZ * dt</returns>
        public float Atualizar(float dt, float dx, float dz, bool correr, bool agachar, bool saltar, bool tocandoChao, bool podeLevantar, int sentido = 1)
        {
            DeuPasso = Pulou = false; Impacto = 0;
            bool antes = NoChao; NoChao = tocandoChao && VelY <= 0;
            if (NoChao && !antes) Impacto = -VelY;
            if (NoChao || antes) foraDoChao = 0; else foraDoChao += dt;     // conta a partir do primeiro quadro no ar
            if (antes && !NoChao && VelY < 0) VelY = 0;          // saiu de uma beirada: comeca a cair do zero

            Agachado = agachar || (Agachado && !podeLevantar);
            if (Folego <= 0) Cansado = true; else if (Folego >= .3f) Cansado = false;
            bool movendo = dx * dx + dz * dz > .01f;
            Correndo = correr && movendo && !Agachado && !Cansado;

            float alvo = Agachado ? c.agachado : Correndo ? c.correr : c.andar, a = (NoChao ? c.aceleracao : c.aceleracaoNoAr) * dt;
            float ex = dx * alvo - VelX, ez = dz * alvo - VelZ, e = (float)Math.Sqrt(ex * ex + ez * ez);
            if (e <= a || e < 1e-5f) { VelX += ex; VelZ += ez; } else { VelX += ex / e * a; VelZ += ez / e * a; }

            Folego = Math.Min(1, Math.Max(0, Folego + (Correndo ? -dt / c.folegoCorrida : dt / c.folegoDescanso)));

            querPular = saltar ? 0 : querPular + dt;
            float y;
            if (querPular < Memoria && foraDoChao < Coiote && VelY <= 0 && !Agachado && Folego > c.custoPulo)
            {
                VelY = (float)Math.Sqrt(2 * c.gravidade * c.alturaPulo); Pulou = true; NoChao = false; querPular = foraDoChao = 99; Folego -= c.custoPulo;
            }
            if (NoChao) { VelY = -Math.Max(3, Velocidade * 1.2f); y = VelY * dt; }        // gruda no chao em rampas e degraus
            else { y = VelY * dt - c.gravidade * dt * dt / 2; VelY = Math.Max(-30, VelY - c.gravidade * dt); }

            if (NoChao && Velocidade > .25f)
            {
                float passo = Agachado ? c.passoAgachado : Velocidade > (c.andar + c.correr) / 2 ? c.passoCorrer : c.passoAndar;
                float f = Fase + sentido * Velocidade * dt / (2 * passo);
                DeuPasso = Math.Floor(f * 2 - .5f) != Math.Floor(Fase * 2 - .5f);
                Fase = f - (float)Math.Floor(f);
            }
            return y;
        }

        public void BateuNoTeto() { if (VelY > 0) VelY = 0; }

        public float SomDoPasso { get { return Agachado ? c.somAgachado : Velocidade > (c.andar + c.correr) / 2 ? c.somCorrer : c.somAndar; } }
        public float SomDoPulo { get { return c.somPulo; } }
        /// cair mais forte faz mais barulho
        public static float SomDaQueda(float impacto) { return impacto < 1.5f ? 0 : Math.Min(22, 2.2f * impacto); }
    }
}
