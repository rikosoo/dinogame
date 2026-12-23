using UnityEngine;

namespace Ninhada
{
    public class Gerador : Interativo
    {
        public AudioSource motor, partida;
        public bool Ligado { get; private set; }
        public override float Tempo { get { return 4; } }
        public override bool Pode { get { return Jogo.I.TemFusivel && !Ligado; } }
        public override string Texto { get { return Ligado ? null : Jogo.I.TemFusivel ? "[segure E] Ligar o gerador" : "Falta um fusível"; } }
        public override void Usar(Jogador j)
        {
            Ligado = true; partida.Play(); motor.PlayDelayed(3.2f);
            Ruido.Emitir(transform.position, 60); Jogo.I.LigouGerador();
        }
    }
}
