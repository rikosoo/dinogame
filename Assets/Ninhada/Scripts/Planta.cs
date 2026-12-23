using System.Collections.Generic;
using UnityEngine;

namespace Ninhada
{
    public struct Bloco { public string nome, material; public Vector3 centro, tamanho; }
    /// colisor zero = objeto sem colisao
    public struct Objeto { public string modelo; public Vector3 pos; public float giro; public Vector3 colisor; public float escala; }
    /// abre: +1 a folha gira para +X, -1 para -X
    public struct PortaInfo { public float x, z; public int abre; }
    public struct LuzInfo { public Vector3 pos; public Color cor; public float forca, alcance; public bool falha; }

    /// <summary>A planta do nivel, so com dados. Mude aqui e use o menu Ninhada > Montar cena.</summary>
    public static class Planta
    {
        public const float Altura = 3f, E = .3f, PortaL = 1.6f, PortaA = 2.35f;
        public static readonly Vector3 InicioJogador = new Vector3(0, .1f, -1.1f);
        public static readonly Vector3 InicioCriatura = new Vector3(-7f, 0, 17.6f);
        public static readonly Vector3 PosFusivel = new Vector3(8.2f, .885f, 6.15f);
        public static readonly Vector3 PosGerador = new Vector3(7.6f, 0, 26.6f);
        public static readonly Vector3 PosPainel = new Vector3(.93f, 0, -.75f);

        public static readonly Vector3[] Pontos =
        {
            new Vector3(0,0,2), new Vector3(0,0,8.5f), new Vector3(0,0,16), new Vector3(0,0,24), new Vector3(0,0,28.5f),
            new Vector3(4,0,8.5f), new Vector3(7.5f,0,10), new Vector3(7.5f,0,16), new Vector3(7.5f,0,22), new Vector3(4,0,24),
            new Vector3(-4,0,16), new Vector3(-4.5f,0,13.5f),
        };

        public static readonly PortaInfo[] Portas =
        {
            new PortaInfo { x = 1.5f, z = 8.5f, abre = 1 }, new PortaInfo { x = -1.5f, z = 16f, abre = -1 }, new PortaInfo { x = 1.5f, z = 24f, abre = 1 },
        };

        public static List<Bloco> Blocos()
        {
            var b = new List<Bloco>();
            Area(b, "Corredor", -1.5f, 1.5f, 0, 30, "azulejo"); Area(b, "Laboratorio", 1.5f, 9.5f, 5, 12, "azulejo");
            Area(b, "Tunel", 6.6f, 8.4f, 12, 20, "concreto"); Area(b, "Gerador", 1.5f, 9.5f, 20, 28, "concreto");
            Area(b, "Ninho", -9.5f, -1.5f, 12, 20, "concreto"); Area(b, "Poco", -1.2f, 1.2f, -2.5f, 0, "concreto");
            ParedeZ(b, 1.5f, 0, 30, 8.5f, 24f); ParedeZ(b, -1.5f, 0, 30, 16f); ParedeX(b, 30, -1.5f, 1.5f);
            ParedeX(b, 0, -1.5f, 1.5f, 0f);
            ParedeZ(b, 1.2f, -2.5f, 0); ParedeZ(b, -1.2f, -2.5f, 0); ParedeX(b, -2.5f, -1.2f, 1.2f);
            ParedeX(b, 5, 1.5f, 9.5f); ParedeX(b, 12, 1.5f, 9.5f, 7.5f); ParedeZ(b, 9.5f, 5, 12);
            ParedeZ(b, 6.6f, 12, 20); ParedeZ(b, 8.4f, 12, 20);
            ParedeX(b, 20, 1.5f, 9.5f, 7.5f); ParedeX(b, 28, 1.5f, 9.5f); ParedeZ(b, 9.5f, 20, 28);
            ParedeX(b, 12, -9.5f, -1.5f); ParedeX(b, 20, -9.5f, -1.5f); ParedeZ(b, -9.5f, 12, 20);
            return b;
        }

        static void Area(List<Bloco> b, string n, float x0, float x1, float z0, float z1, string piso)
        {
            var c = new Vector3((x0 + x1) / 2, 0, (z0 + z1) / 2); var t = new Vector3(x1 - x0, .2f, z1 - z0);
            b.Add(new Bloco { nome = "Piso " + n, material = piso, centro = c + Vector3.down * .1f, tamanho = t });
            b.Add(new Bloco { nome = "Teto " + n, material = "concreto", centro = c + Vector3.up * (Altura + .1f), tamanho = t });
        }
        static void ParedeX(List<Bloco> b, float z, float a, float c, params float[] vaos) { Parede(b, true, z, a, c, vaos); }
        static void ParedeZ(List<Bloco> b, float x, float a, float c, params float[] vaos) { Parede(b, false, x, a, c, vaos); }
        static void Parede(List<Bloco> b, bool emX, float fixo, float a, float c, float[] vaos)
        {
            float p = a;
            foreach (var v in vaos)
            {
                Trecho(b, emX, fixo, p, v - PortaL / 2, 0, Altura);
                Trecho(b, emX, fixo, v - PortaL / 2, v + PortaL / 2, PortaA, Altura);
                p = v + PortaL / 2;
            }
            Trecho(b, emX, fixo, p, c, 0, Altura);
        }
        static void Trecho(List<Bloco> b, bool emX, float fixo, float a, float c, float y0, float y1)
        {
            if (c - a < .01f) return;
            float m = (a + c) / 2, y = (y0 + y1) / 2;
            b.Add(new Bloco
            {
                nome = "Parede", material = "concreto",
                centro = emX ? new Vector3(m, y, fixo) : new Vector3(fixo, y, m),
                tamanho = emX ? new Vector3(c - a, y1 - y0, E) : new Vector3(E, y1 - y0, c - a)
            });
        }

        static Objeto O(string m, float x, float z, float giro, float cx = 0, float cy = 0, float cz = 0, float y = 0, float escala = 1)
        { return new Objeto { modelo = m, pos = new Vector3(x, y, z), giro = giro, colisor = new Vector3(cx, cy, cz), escala = escala }; }

        public static List<Objeto> Objetos()
        {
            var o = new List<Objeto>
            {
                O("Elevador", 0, -1.25f, 180),
                O("Mesa", 8.0f, 5.75f, 0, 1.8f, .9f, .8f), O("Mesa", 5.0f, 5.75f, 0, 1.8f, .9f, .8f), O("Mesa", 4.2f, 11.2f, 180, 1.8f, .9f, .8f),
                O("Armario", 9.05f, 8.2f, -90, .9f, 2, .5f), O("Armario", 9.05f, 9.2f, -90, .9f, 2, .5f), O("Armario", 2.4f, 5.45f, 0, .9f, 2, .5f),
                O("Caixote", .95f, 12.6f, 8, .8f, .8f, .8f), O("Barril", -1.0f, 5.2f, 0, .6f, .9f, .6f), O("Barril", -.95f, 26.6f, 40, .6f, .9f, .6f),
                O("Barril", 1.0f, 19.4f, 70, .6f, .9f, .6f), O("Armario", -1.05f, 21.2f, 90, .9f, 2, .5f),
                O("Gerador", PosGerador.x, PosGerador.z, 180, 2f, 1.4f, 1.1f),
                O("Caixote", 2.3f, 27.2f, 0, .8f, .8f, .8f), O("Caixote", 3.2f, 27.3f, 14, .8f, .8f, .8f), O("Caixote", 2.7f, 27.25f, 30, .8f, .8f, .8f, .81f),
                O("Barril", 8.9f, 21.0f, 0, .6f, .9f, .6f), O("Barril", 5.0f, 20.7f, 30, .6f, .9f, .6f), O("Barril", 4.3f, 20.6f, 90, .6f, .9f, .6f),
                O("Ninho", -7f, 16f, 0),
                O("Ovo", -7.4f, 16.3f, 0, .4f, .5f, .4f), O("Ovo", -6.8f, 15.6f, 50, .4f, .5f, .4f, 0, 1.1f), O("Ovo", -7.5f, 15.5f, 110, .4f, .5f, .4f, 0, .85f), O("Ovo", -6.6f, 16.4f, 200, .4f, .5f, .4f, 0, .95f),
                O("Casulo", -9.05f, 13.6f, 90, .7f, 1.9f, .6f), O("Casulo", -9.05f, 15.2f, 90, .7f, 1.9f, .6f), O("Casulo", -9.05f, 17.0f, 90, .7f, 1.9f, .6f),
                O("Casulo", -7.6f, 19.55f, 180, .7f, 1.9f, .6f), O("Casulo", -5.8f, 19.55f, 180, .7f, 1.9f, .6f), O("Casulo", -6.6f, 12.45f, 0, .7f, 1.9f, .6f),
                O("Casulo", 8.05f, 17.6f, -90, 0, 0, 0, 0, .8f), O("Ovo", 6.95f, 14.2f, 0, .4f, .5f, .4f),
            };
            for (float z = 1; z < 30; z += 2) o.Add(O("Canos", -1.1f, z, 0, 0, 0, 0, 2.8f));
            return o;
        }

        static readonly Color Fria = new Color(.70f, .86f, .80f), Verm = new Color(1f, .12f, .06f), Quente = new Color(1f, .62f, .32f);
        static LuzInfo L(float x, float z, Color c, float f, float a, bool falha) { return new LuzInfo { pos = new Vector3(x, 2.95f, z), cor = c, forca = f, alcance = a, falha = falha }; }
        public static readonly LuzInfo[] Luzes =
        {
            L(0, 3.2f, Fria, 1.0f, 7, true), L(0, 14, Verm, .7f, 6, false), L(0, 25.5f, Fria, .8f, 6.5f, true),
            L(5.5f, 8.5f, Fria, .9f, 7, true), L(7.5f, 16, Verm, .5f, 5, false), L(5.5f, 24, Quente, .8f, 7, true), L(-6.2f, 16, Verm, .7f, 7, false),
        };
    }
}
