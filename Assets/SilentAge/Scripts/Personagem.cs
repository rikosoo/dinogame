using Ninhada;
using UnityEngine;

namespace SilentAge
{
    /// <summary>Liga os controles e a fisica da Unity as regras de Locomocao, e avisa o mundo do barulho.</summary>
    [RequireComponent(typeof(CharacterController))]
    public class Personagem : MonoBehaviour
    {
        /// camada do jogador, ignorada pela camera e pelo teste de teto (Ignore Raycast)
        public const int Camada = 2; public const int Mundo = ~(1 << Camada);
        public ConfigMovimento config = new ConfigMovimento();
        public CameraJogador cam; public AudioSource som; public AudioClip[] passos; public AudioClip queda;
        public float alturaEmPe = 1.78f, alturaAgachado = 1.2f, giro = 11;

        public Locomocao Mov { get; private set; }
        public string Piso { get; private set; }
        public float UltimoSom { get; private set; }
        CharacterController cc;

        void Awake() { cc = GetComponent<CharacterController>(); Mov = new Locomocao(config); Piso = "Terra"; }

        void Update()
        {
            if (Time.timeScale == 0) return;
            float dt = Time.deltaTime; Vector2 m = Vector2.ClampMagnitude(Entrada.Mover, 1);
            Vector3 dir = Quaternion.Euler(0, cam.Yaw, 0) * new Vector3(m.x, 0, m.y);

            // em 1a pessoa o corpo segue o olhar; em 3a, vira para onde anda
            Quaternion alvo = cam.PrimeiraPessoa ? Quaternion.Euler(0, cam.Yaw, 0) : dir.sqrMagnitude > .01f ? Quaternion.LookRotation(dir) : transform.rotation;
            transform.rotation = Quaternion.Slerp(transform.rotation, alvo, 1 - Mathf.Exp(-(cam.PrimeiraPessoa ? 25 : giro) * dt));
            int sentido = Vector3.Dot(transform.forward, new Vector3(Mov.VelX, 0, Mov.VelZ)) < -.2f ? -1 : 1;

            float y = Mov.Atualizar(dt, dir.x, dir.z, Entrada.Correr, Entrada.Agachar, Entrada.Saltar, cc.isGrounded, PodeLevantar(), sentido);
            float h = Mov.Agachado ? alturaAgachado : alturaEmPe; if (cc.height != h) { cc.height = h; cc.center = Vector3.up * h / 2; }
            var bateu = cc.Move(new Vector3(Mov.VelX * dt, y, Mov.VelZ * dt));
            if ((bateu & CollisionFlags.Above) != 0) Mov.BateuNoTeto();
            if ((bateu & CollisionFlags.Sides) != 0) { Mov.VelX = Mathf.Lerp(Mov.VelX, cc.velocity.x, .5f); Mov.VelZ = Mathf.Lerp(Mov.VelZ, cc.velocity.z, .5f); }

            if (Mov.DeuPasso) Barulho(Mov.SomDoPasso, Mov.Agachado ? .12f : Mov.Correndo ? .85f : .4f, passos[Random.Range(0, passos.Length)], Random.Range(.92f, 1.08f));
            if (Mov.Pulou) Barulho(Mov.SomDoPulo, .3f, passos[0], 1.25f);
            float q = Locomocao.SomDaQueda(Mov.Impacto); if (q > 0) Barulho(q, Mathf.Clamp01(q / 16), queda, .8f);
        }

        bool PodeLevantar()
        {
            float r = cc.radius * .9f; Vector3 p = transform.position;
            return !Physics.CheckCapsule(p + Vector3.up * (alturaAgachado - r), p + Vector3.up * (alturaEmPe - r + .03f), r, Mundo, QueryTriggerInteraction.Ignore);
        }

        void Barulho(float alcance, float volume, AudioClip clip, float tom)
        {
            RaycastHit h; Collider c = Physics.Raycast(transform.position + Vector3.up * .3f, Vector3.down, out h, .8f, Mundo, QueryTriggerInteraction.Ignore) ? h.collider : null;
            string n; float k = Superficie.Em(c, out n); Piso = n; UltimoSom = alcance * k;
            som.pitch = tom; som.PlayOneShot(clip, Mathf.Clamp01(volume * Mathf.Sqrt(k)));
            Ruido.Emitir(transform.position, UltimoSom);
        }
    }
}
