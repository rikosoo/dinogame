using UnityEngine;

namespace Ninhada
{
    [RequireComponent(typeof(CharacterController))]
    public class Jogador : MonoBehaviour
    {
        public Camera cam; public Transform mao; public Light facho; public AudioSource sons, manivela, coracao;
        public AudioClip[] passos; public AudioClip clique;
        [Header("Movimento (m/s)")] public float andar = 2.6f, correr = 4.7f, agachar = 1.2f, sensibilidade = 2f;
        [Header("Alcance do barulho (m)")] public float ruidoAndar = 6, ruidoCorrer = 15, ruidoAgachar = 1.3f, ruidoManivela = 8;
        [Header("Lanterna")] public float duracao = 70, recarga = 9;

        public bool Agachado { get; private set; }
        public float Bateria { get; private set; }
        public float Folego { get; private set; }
        public float Progresso { get; private set; }
        public string Dica { get; private set; }
        public bool Preso { get; set; }
        CharacterController cc; float yaw, pitch, altura = 1.65f, queda, passo, balanco, proxManivela, forcaFacho; bool ligada = true, cansado, soltouE = true;
        Quaternion maoRot; Interativo alvo;

        void Awake()
        {
            cc = GetComponent<CharacterController>(); Bateria = .7f; Folego = 1; forcaFacho = facho.intensity;
            yaw = transform.eulerAngles.y; maoRot = cam.transform.rotation;
        }
        void Start() { Cursor.lockState = CursorLockMode.Locked; Cursor.visible = false; }

        void Update()
        {
            Ruido.Atenuar(Time.deltaTime);
            if (Time.timeScale == 0) return;
            if (!Preso) { Olhar(); Andar(); Interagir(); } else { Dica = null; Progresso = 0; if (manivela.isPlaying) manivela.Stop(); }
            Lanterna();
        }

        void Olhar()
        {
            Vector2 d = Entrada.Olhar * sensibilidade; yaw += d.x; pitch = Mathf.Clamp(pitch - d.y, -80, 80);
            transform.rotation = Quaternion.Euler(0, yaw, 0); cam.transform.localRotation = Quaternion.Euler(pitch, 0, Mathf.Sin(balanco * .5f) * .35f);
        }

        void Andar()
        {
            float dt = Time.deltaTime; Vector2 m = Vector2.ClampMagnitude(Entrada.Mover, 1);
            Agachado = Entrada.Agachar;
            if (Folego <= 0) cansado = true; if (Folego > .35f) cansado = false;
            bool correndo = Entrada.Correr && !Agachado && !cansado && m.y > 0;
            Folego = Mathf.Clamp01(Folego + (correndo ? -dt / 6f : dt / 9f));
            float v = Agachado ? agachar : correndo ? correr : andar;
            queda = cc.isGrounded ? -2 : queda - 18 * dt;
            cc.Move((transform.TransformDirection(new Vector3(m.x, 0, m.y)) * v + Vector3.up * queda) * dt);
            cc.height = Agachado ? 1.1f : 1.75f; cc.center = Vector3.up * cc.height / 2;
            float real = new Vector2(cc.velocity.x, cc.velocity.z).magnitude;
            if (real > .3f)
            {
                balanco += dt * real * 3.4f; passo += real * dt;
                if (passo > (correndo ? 2.1f : Agachado ? 1.0f : 1.45f))
                {
                    passo = 0; sons.pitch = Random.Range(.9f, 1.08f);
                    sons.PlayOneShot(passos[Random.Range(0, passos.Length)], Agachado ? .12f : correndo ? .9f : .45f);
                    Ruido.Emitir(transform.position, Agachado ? ruidoAgachar : correndo ? ruidoCorrer : ruidoAndar);
                }
            }
            altura = Mathf.Lerp(altura, Agachado ? .95f : 1.65f, dt * 9);
            cam.transform.localPosition = new Vector3(Mathf.Sin(balanco * .5f) * .025f, altura + Mathf.Sin(balanco) * .03f, 0);
        }

        void Lanterna()
        {
            float dt = Time.deltaTime;
            if (!Preso && Entrada.Lanterna) { ligada = !ligada; sons.PlayOneShot(clique, .5f); Ruido.Emitir(transform.position, 1.5f); }
            bool girando = !Preso && Entrada.Manivela && Bateria < 1;
            if (girando)
            {
                Bateria = Mathf.Min(1, Bateria + dt / recarga);
                if (!manivela.isPlaying) manivela.Play();
                if (Time.time > proxManivela) { proxManivela = Time.time + .4f; Ruido.Emitir(transform.position, ruidoManivela); }
            }
            else { if (manivela.isPlaying) manivela.Stop(); if (ligada) Bateria = Mathf.Max(0, Bateria - dt / duracao); }
            float f = Mathf.Lerp(.25f, 1, Mathf.InverseLerp(0, .3f, Bateria));
            if (Bateria < .2f) f *= Mathf.PerlinNoise(Time.time * 14, 0) > .38f ? 1 : .15f;
            facho.enabled = ligada && Bateria > 0; facho.intensity = forcaFacho * f;
            maoRot = Quaternion.Slerp(maoRot, cam.transform.rotation, 1 - Mathf.Exp(-14 * dt)); mao.rotation = maoRot;
            mao.localPosition = new Vector3(.24f, -.23f + (girando ? Mathf.Sin(Time.time * 20) * .008f : 0), .42f);
        }

        void Interagir()
        {
            RaycastHit h; Interativo i = null;
            if (Physics.Raycast(cam.transform.position, cam.transform.forward, out h, 2.3f, ~0, QueryTriggerInteraction.Ignore)) i = h.collider.GetComponentInParent<Interativo>();
            if (i != alvo) { alvo = i; Progresso = 0; }
            Dica = i ? i.Texto : null;
            if (!Entrada.Usar) { soltouE = true; Progresso = 0; }
            if (!i || Dica == null || !i.Pode) { Progresso = 0; return; }
            if (i.Tempo <= 0) { if (Entrada.UsarAgora) { soltouE = false; i.Usar(this); } }
            else if (Entrada.Usar && soltouE)
            {
                Progresso += Time.deltaTime / i.Tempo;
                if (Progresso >= 1) { Progresso = 0; soltouE = false; i.Usar(this); }
            }
        }

        /// <summary>A camera e puxada para a cabeca da criatura.</summary>
        public void Encarar(Vector3 ponto, float dt)
        {
            var q = Quaternion.LookRotation(ponto - cam.transform.position);
            cam.transform.rotation = Quaternion.Slerp(cam.transform.rotation, q, 1 - Mathf.Exp(-12 * dt)) * Quaternion.Euler(Random.insideUnitSphere * .6f);
        }
    }
}
