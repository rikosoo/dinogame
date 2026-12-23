using UnityEngine;

namespace SilentAge
{
    /// <summary>Quanto o piso amplifica ou abafa os passos. Sem este componente, vale 1.</summary>
    public class Superficie : MonoBehaviour
    {
        public string nome = "Piso"; public float multiplicador = 1;
        public static float Em(Collider c, out string nome)
        {
            var s = c ? c.GetComponentInParent<Superficie>() : null; nome = s ? s.nome : "Terra"; return s ? s.multiplicador : 1;
        }
    }
}
