using System.Collections.Generic;
using UnityEngine;

namespace SilentAge
{
    /// <summary>Escolhe a animacao. As de passada seguem Locomocao.Fase, entao o pe toca o chao junto com o som.</summary>
    public class AnimadorPersonagem : MonoBehaviour
    {
        public Animation anim; public Personagem dono;
        readonly Dictionary<string, AnimationState> clipes = new Dictionary<string, AnimationState>(); string atual; float noAr;

        void Awake()
        {
            anim.playAutomatically = false; anim.cullingType = AnimationCullingType.AlwaysAnimate;
            foreach (AnimationState s in anim) { string n = s.name.Substring(s.name.LastIndexOf('|') + 1); s.wrapMode = WrapMode.Loop; clipes[n] = s; }
            foreach (var n in new[] { "Parado", "Andar", "Correr", "AgachadoParado", "AgachadoAndar", "Ar" }) if (!clipes.ContainsKey(n)) Debug.LogError("SilentAge: falta a animação " + n + " em Davi.fbx");
        }
        void Start() { Tocar("Parado", 0); }

        void LateUpdate()
        {
            var m = dono.Mov; float v = m.Velocidade; noAr = m.NoChao ? 0 : noAr + Time.deltaTime;
            if (m.Pulou || noAr > .15f || (atual == "Ar" && !m.NoChao)) Tocar("Ar", .12f);
            else if (m.Agachado) Tocar(v > .25f ? "AgachadoAndar" : "AgachadoParado", .22f);
            else if (v <= .25f) Tocar("Parado", .2f);
            else Tocar(v > (dono.config.andar + dono.config.correr) / 2 ? "Correr" : "Andar", .18f);
            Fase("Andar", m.Fase); Fase("Correr", m.Fase); Fase("AgachadoAndar", m.Fase);
        }
        void Fase(string n, float f) { AnimationState s; if (clipes.TryGetValue(n, out s)) { s.speed = 0; s.normalizedTime = f; } }
        void Tocar(string n, float t)
        {
            AnimationState s; if (n == atual || !clipes.TryGetValue(n, out s)) return;
            atual = n; if (t <= 0) anim.Play(s.name); else anim.CrossFade(s.name, t);
        }
    }
}
