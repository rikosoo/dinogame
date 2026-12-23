using System.Collections.Generic;
using UnityEngine;

namespace Ninhada
{
    public class Porta : Interativo
    {
        public static readonly List<Porta> Todas = new List<Porta>();
        public Transform folha;
        public float anguloAberta = 95;
        public AudioSource som;
        public bool Aberta { get; private set; }
        /// centro do vao, e nao a dobradica
        public Vector3 Centro { get; private set; }
        float atual, velocidade = 120; Quaternion fechada;

        void Awake() { fechada = folha.localRotation; Centro = transform.position; }
        void OnEnable() { Todas.Add(this); }
        void OnDisable() { Todas.Remove(this); }
        public override string Texto { get { return (Aberta ? "[E] Fechar" : "[E] Abrir") + "  (agachado faz menos barulho)"; } }
        public override void Usar(Jogador j) { Mover(!Aberta, j.Agachado); Ruido.Emitir(Centro, j.Agachado ? 3.5f : 10f); }

        public void Mover(bool abrir, bool devagar)
        {
            if (Aberta == abrir) return;
            Aberta = abrir; velocidade = devagar ? 45 : 150;
            som.volume = devagar ? .25f : .9f; som.pitch = devagar ? .75f : Random.Range(.95f, 1.1f); som.Play();
        }
        void Update()
        {
            atual = Mathf.MoveTowards(atual, Aberta ? anguloAberta : 0, velocidade * Time.deltaTime);
            folha.localRotation = fechada * Quaternion.Euler(0, atual, 0);
        }
    }
}
