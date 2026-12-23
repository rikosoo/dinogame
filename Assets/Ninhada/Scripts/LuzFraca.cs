using UnityEngine;

namespace Ninhada
{
    /// <summary>Lampada que falha; vira luz de emergencia quando o gerador liga.</summary>
    public class LuzFraca : MonoBehaviour
    {
        public Light luz; public Renderer tubo; public bool falha; public Color corEmissao = Color.white;
        float baseI, alvo = 1, prox, fase; bool emergencia; MaterialPropertyBlock bloco;
        void Awake() { baseI = luz.intensity; fase = Random.value * 10; bloco = new MaterialPropertyBlock(); }
        public void Emergencia() { emergencia = true; corEmissao = luz.color = new Color(1, .13f, .06f); baseI = 1.3f; }
        void Update()
        {
            float f = 1;
            if (emergencia) f = .35f + .65f * Mathf.Abs(Mathf.Sin(Time.time * 2.2f + transform.position.z * .12f));
            else if (falha)
            {
                if (Time.time > prox) { alvo = Random.value < .3f ? Random.Range(0f, .3f) : 1; prox = Time.time + (alvo < .5f ? Random.Range(.03f, .3f) : Random.Range(.05f, 2.5f)); }
                f = alvo;
            }
            else f = .85f + .15f * Mathf.Sin(Time.time * 1.3f + fase);
            luz.intensity = baseI * f;
            if (tubo) { tubo.GetPropertyBlock(bloco); bloco.SetColor("_EmissionColor", corEmissao * f * 1.6f); tubo.SetPropertyBlock(bloco); }
        }
    }
}
