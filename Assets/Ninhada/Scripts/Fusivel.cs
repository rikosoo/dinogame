namespace Ninhada
{
    public class Fusivel : Interativo
    {
        public override string Texto { get { return "[E] Pegar fusível"; } }
        public override void Usar(Jogador j) { Jogo.I.PegouFusivel(); gameObject.SetActive(false); }
    }
}
