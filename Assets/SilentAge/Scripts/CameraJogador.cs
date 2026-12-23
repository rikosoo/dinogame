using Ninhada;
using UnityEngine;
using UnityEngine.Rendering;

namespace SilentAge
{
    /// <summary>
    /// Uma camera so para as duas visoes. A 3a pessoa e a 1a com um braco esticado ate o ombro:
    /// trocar de visao so encolhe ou estica o braco, sem mexer na direcao do olhar nem no movimento.
    /// </summary>
    [DefaultExecutionOrder(-10)]
    public class CameraJogador : MonoBehaviour
    {
        public Personagem dono; public Camera cam; public Renderer[] corpo;
        [Header("Terceira pessoa (m)")] public float distancia = 2.7f, ombro = .48f, acima = .12f, raio = .18f;
        [Header("Geral")] public float sensibilidade = 2, tempoTroca = .35f, fovPrimeira = 72, fovTerceira = 60; public bool balanco = true;
        /// corpo some (mas mantem a sombra) quando a camera chega mais perto que isto
        public float sumirCorpo = .75f;

        public bool PrimeiraPessoa { get; private set; }
        public float Yaw { get; private set; }
        public float DistanciaReal { get; private set; }
        float pitch, troca = 1, olhos, braco, lado, passada; bool visivel = true, pausado;

        void Start() { Yaw = dono.transform.eulerAngles.y; olhos = 1.64f; braco = distancia; lado = ombro; Pausar(false); }
        void OnDisable() { Time.timeScale = 1; AudioListener.pause = false; }

        void Pausar(bool p) { pausado = p; Time.timeScale = p ? 0 : 1; AudioListener.pause = p; Cursor.lockState = p ? CursorLockMode.None : CursorLockMode.Locked; Cursor.visible = p; }
        public bool Pausado { get { return pausado; } }

        void Update()
        {
            if (Entrada.Pausa) Pausar(!pausado); else if (pausado && Entrada.Clique) Pausar(false);
            if (pausado) return;
            Vector2 d = Entrada.Olhar * sensibilidade; Yaw += d.x; pitch = Mathf.Clamp(pitch - d.y, -75, 78);
            if (Entrada.TrocarCamera) PrimeiraPessoa = !PrimeiraPessoa;
        }

        void LateUpdate()
        {
            float dt = Time.deltaTime; if (dt <= 0) return;
            troca = Mathf.MoveTowards(troca, PrimeiraPessoa ? 0 : 1, dt / tempoTroca); float t = Mathf.SmoothStep(0, 1, troca);
            olhos = Mathf.Lerp(olhos, dono.Mov.Agachado ? 1.02f : 1.64f, 1 - Mathf.Exp(-10 * dt));
            var rot = Quaternion.Euler(pitch, Yaw, 0); Vector3 p = dono.transform.position + Vector3.up * olhos;
            if (balanco)
            {
                passada = Mathf.Lerp(passada, dono.Mov.NoChao ? Mathf.Clamp01(dono.Mov.Velocidade / 4) : 0, 1 - Mathf.Exp(-8 * dt));
                float f = dono.Mov.Fase * Mathf.PI * 2; p += (Vector3.up * Mathf.Cos(f * 2) * .028f + rot * Vector3.right * Mathf.Sin(f) * .018f) * passada * (1 - t);
            }
            // 1o para o lado do ombro, 2o para tras. Encolhe na hora ao bater em algo e volta devagar.
            Vector3 l = rot * Vector3.right; float querLado = ombro * t; lado = Livre(p, l, querLado, lado, dt); Vector3 o = p + l * lado;
            Vector3 tras = (rot * new Vector3(0, acima, -1)).normalized; braco = Livre(o, tras, distancia * t, braco, dt);
            Vector3 pos = o + tras * braco; DistanciaReal = Vector3.Distance(pos, p);
            cam.transform.SetPositionAndRotation(pos, rot); cam.fieldOfView = Mathf.Lerp(fovPrimeira, fovTerceira, t) + Mathf.Clamp01((dono.Mov.Velocidade - 3) / 2) * 4;

            bool v = DistanciaReal > (visivel ? sumirCorpo : sumirCorpo + .1f);     // folga para nao piscar no limite
            if (v != visivel) { visivel = v; foreach (var r in corpo) r.shadowCastingMode = v ? ShadowCastingMode.On : ShadowCastingMode.ShadowsOnly; }
        }

        float Livre(Vector3 de, Vector3 dir, float quer, float atual, float dt)
        {
            RaycastHit h; float max = quer;
            if (quer > .001f && Physics.SphereCast(de, raio, dir, out h, quer, Personagem.Mundo, QueryTriggerInteraction.Ignore)) max = h.distance;
            if (max < quer - .001f || atual > quer) { if (atual > max) return max; }
            return Mathf.Min(max, Mathf.Lerp(atual, max, 1 - Mathf.Exp(-9 * dt)));
        }
    }
}
