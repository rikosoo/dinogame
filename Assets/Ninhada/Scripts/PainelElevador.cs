using UnityEngine;

namespace Ninhada
{
    public class PainelElevador : Interativo
    {
        public override bool Pode { get { return Jogo.I.TemEnergia; } }
        public override string Texto { get { return Jogo.I.TemEnergia ? "[E] SUBIR" : "Sem energia"; } }
        public override void Usar(Jogador j) { Jogo.I.Fugir(); }
    }
}
