using UnityEngine;

namespace Ninhada
{
    public abstract class Interativo : MonoBehaviour
    {
        /// segundos segurando E (0 = um toque)
        public virtual float Tempo { get { return 0; } }
        /// texto na tela; null = nada a fazer
        public abstract string Texto { get; }
        public virtual bool Pode { get { return true; } }
        public abstract void Usar(Jogador j);
    }
}
