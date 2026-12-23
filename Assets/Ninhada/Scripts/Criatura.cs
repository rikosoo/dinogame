using System.Collections;
using UnityEngine;
using UnityEngine.AI;

namespace Ninhada
{
    /// <summary>Cega. Vaga pelo laboratorio, investiga sons fracos, caca sons fortes e mata ao toque.</summary>
    [RequireComponent(typeof(NavMeshAgent))]
    public class Criatura : MonoBehaviour
    {
        public enum Estado { Dormindo, Vagando, Investigando, Cacando, Farejando, Matando }
        public Animation anim; public AudioSource voz, corpo;
        public AudioClip vozImitada, grito, estalo, respiro; public AudioClip[] garras;
        [Header("Velocidades (m/s)")] public float vagar = 1.5f, investigar = 2.5f, cacar = 5.1f;
        [Header("Sentidos")] public float limiarCaca = .4f, toque = 1.15f, toqueParado = .8f;
        [Range(0, 1)] public float instinto = .4f;

        public Estado Atual { get; private set; }
        public Transform Cabeca { get; private set; }
        NavMeshAgent ag; Jogador jog; AnimationState parado, andando, correndo, atacando, farejando, tocando;
        float fim, proxVoz, proxRuido, proxPorta, faseAnt, ultimoSom, presoDesde; Vector3 destino;

        void Awake()
        {
            ag = GetComponent<NavMeshAgent>(); ag.enabled = false;
            foreach (AnimationState s in anim)
            {
                if (s.name.EndsWith("Parado")) parado = s; else if (s.name.EndsWith("Andar")) andando = s; else if (s.name.EndsWith("Correr")) correndo = s;
                else if (s.name.EndsWith("Atacar")) atacando = s; else if (s.name.EndsWith("Farejar")) farejando = s;
            }
            foreach (var s in new[] { parado, andando, correndo, farejando }) if (s != null) s.wrapMode = WrapMode.Loop;
            if (atacando != null) atacando.wrapMode = WrapMode.ClampForever;
            anim.cullingType = AnimationCullingType.AlwaysAnimate;
            foreach (var t in GetComponentsInChildren<Transform>()) if (t.name == "cabeca") Cabeca = t;
            if (!Cabeca) Cabeca = transform;
        }
        void OnEnable() { Ruido.Ouvido += Ouvir; }
        void OnDisable() { Ruido.Ouvido -= Ouvir; }

        /// <summary>Chamado pelo Jogo depois que o NavMesh existe.</summary>
        public void Iniciar(Jogador j) { jog = j; ag.enabled = true; proxVoz = Time.time + 9; Tocar(parado); }
        public void Acordar() { if (Atual == Estado.Dormindo) Vagar(); }

        void Ouvir(Vector3 pos, float raio)
        {
            if (!jog || Atual == Estado.Matando) return;
            float d = Vector3.Distance(transform.position, pos);
            if (d > raio) return;
            bool parede = Physics.Linecast(transform.position + Vector3.up * 1.6f, pos + Vector3.up, ~0, QueryTriggerInteraction.Ignore) && d > 1.5f;
            float i = Ruido.Intensidade(d, raio, parede);
            if (i <= 0) return;
            NavMeshHit h; if (!NavMesh.SamplePosition(pos, out h, 2.5f, NavMesh.AllAreas)) return;
            destino = h.position; ultimoSom = Time.time;
            if (i >= limiarCaca || Atual == Estado.Cacando) Cacar(); else Mudar(Estado.Investigando, investigar);
            ag.SetDestination(destino);
        }

        void Mudar(Estado e, float v) { Atual = e; ag.isStopped = v <= 0; ag.speed = v; ag.acceleration = e == Estado.Cacando ? 16 : 7; presoDesde = Time.time; }
        void Cacar()
        {
            if (Atual == Estado.Cacando) return;
            Mudar(Estado.Cacando, cacar); voz.Stop(); voz.pitch = Random.Range(.92f, 1.05f); voz.PlayOneShot(grito, 1);
        }
        void Vagar()
        {
            // metade do tempo ela ronda a regiao do jogador, para manter a pressao
            var p = Planta.Pontos; Vector3 r = p[Random.Range(0, p.Length)];
            if (Random.value < instinto) for (int k = 0; k < 6; k++) { var c = p[Random.Range(0, p.Length)]; if (Vector3.Distance(c, jog.transform.position) < Vector3.Distance(r, jog.transform.position)) r = c; }
            Mudar(Estado.Vagando, vagar); destino = r; ag.SetDestination(r);
        }
        void Farejar(float t) { Mudar(Estado.Farejando, 0); fim = Time.time + t; voz.pitch = 1; voz.PlayOneShot(respiro, .9f); }
        bool Chegou { get { return !ag.pathPending && ag.remainingDistance < .6f; } }

        void Update()
        {
            if (!jog || !ag.enabled || Atual == Estado.Matando) return;
            switch (Atual)
            {
                case Estado.Vagando: if (Chegou) Farejar(Random.Range(1.5f, 4f)); break;
                case Estado.Investigando: if (Chegou) Farejar(4); break;
                case Estado.Cacando: if (Chegou && Time.time - ultimoSom > .6f) Farejar(5.5f); break;
                case Estado.Farejando: if (Time.time > fim) Vagar(); break;
            }
            if (ag.velocity.magnitude > .2f || ag.isStopped) presoDesde = Time.time; else if (Time.time - presoDesde > 3 && Atual != Estado.Dormindo) Vagar();
            AbrirPortas(); Vozes(); Animar(); Toque();
        }

        void AbrirPortas()
        {
            if (Time.time < proxPorta || Atual == Estado.Dormindo) return; proxPorta = Time.time + .15f;
            foreach (var p in Porta.Todas) if (!p.Aberta && !ag.isStopped && Vector3.Distance(p.Centro, transform.position) < 1.9f) p.Mover(true, false);
        }

        void Vozes()
        {
            if (Atual == Estado.Cacando) return;
            if (Time.time > proxVoz)
            {
                proxVoz = Time.time + Random.Range(22f, 40f); proxRuido = Time.time + 7;
                voz.pitch = 1; voz.PlayOneShot(vozImitada, 1);   // sempre a mesma frase
                if (Vector3.Distance(transform.position, jog.transform.position) < 22) Jogo.I.Legenda("— Socorro. Tem alguém aí? Eu estou aqui embaixo.", 5);
            }
            else if (Time.time > proxRuido) { proxRuido = Time.time + Random.Range(4f, 9f); voz.PlayOneShot(Random.value < .6f ? estalo : respiro, .7f); }
        }

        void Tocar(AnimationState s, float t = .25f) { if (s == null || s == tocando) return; tocando = s; anim.CrossFade(s.name, t); }
        void Animar()
        {
            float v = ag.velocity.magnitude;
            if (v > 3f) { Tocar(correndo); if (correndo != null) correndo.speed = v / 4.2f; }
            else if (v > .15f) { Tocar(andando); if (andando != null) andando.speed = v / 1.6f; }
            else Tocar(Atual == Estado.Farejando ? farejando : parado);
            if (tocando != null && (tocando == andando || tocando == correndo))
            {
                float f = tocando.normalizedTime * 2 % 1;       // dois passos por ciclo
                if (f < faseAnt) { corpo.pitch = Random.Range(.85f, 1.05f); corpo.PlayOneShot(garras[Random.Range(0, garras.Length)], v > 3 ? 1 : .55f); }
                faseAnt = f;
            }
        }

        void Toque()
        {
            Vector3 d = jog.transform.position - transform.position; d.y = 0;
            if (d.magnitude > (jog.Agachado ? toqueParado : toque)) return;
            if (Physics.Linecast(transform.position + Vector3.up, jog.transform.position + Vector3.up * .8f, out var h, ~0, QueryTriggerInteraction.Ignore) && !h.collider.GetComponentInParent<Jogador>()) return;
            StartCoroutine(Matar());
        }

        IEnumerator Matar()
        {
            if (!Jogo.I.Morrer()) yield break;
            Atual = Estado.Matando; ag.isStopped = true; ag.enabled = false;
            voz.Stop(); voz.pitch = 1; voz.spatialBlend = .3f; voz.PlayOneShot(grito, 1); Tocar(atacando, .08f);
            for (float t = 0; t < 1.6f; t += Time.deltaTime)
            {
                Vector3 d = jog.transform.position - transform.position; d.y = 0;
                if (d.sqrMagnitude > .001f) transform.rotation = Quaternion.Slerp(transform.rotation, Quaternion.LookRotation(d), Time.deltaTime * 12);
                // fica a uma distancia em que a cabeca enche a tela sem atravessar a camera
                if (d.sqrMagnitude > .001f) transform.position = Vector3.Lerp(transform.position, jog.transform.position - d.normalized * 1.9f + Vector3.up * (transform.position.y - jog.transform.position.y), Time.deltaTime * 8);
                jog.Encarar(Cabeca.position + transform.forward * .2f, Time.deltaTime); yield return null;
            }
        }
    }
}
