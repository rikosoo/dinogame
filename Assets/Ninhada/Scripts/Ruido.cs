using System;
using UnityEngine;

namespace Ninhada
{
    /// <summary>Todo barulho do jogador passa por aqui. A criatura so escuta; ela nao enxerga.</summary>
    public static class Ruido
    {
        public static event Action<Vector3, float> Ouvido;
        /// 0..1, usado pelo medidor na tela
        public static float Nivel { get; private set; }

        public static void Emitir(Vector3 pos, float raio)
        {
            Nivel = Mathf.Max(Nivel, Mathf.Clamp01(raio / 16f));
            if (Ouvido != null) Ouvido(pos, raio);
        }
        public static void Atenuar(float dt) { Nivel = Mathf.MoveTowards(Nivel, 0, dt * .9f); }
        public static void Zerar() { Nivel = 0; }

        /// <summary>Quao forte o som chega (0 = nao ouviu, 1 = do lado). Paredes abafam.</summary>
        public static float Intensidade(float distancia, float raio, bool parede)
        {
            float alcance = parede ? raio * .65f : raio;
            return alcance <= 0 ? 0 : Mathf.Clamp01(1f - distancia / alcance);
        }
    }
}
