using Ninhada;
using UnityEngine;

namespace SilentAge
{
    /// <summary>Poste que acende quando escuta o jogador. Mostra na pratica ate onde o som chega.</summary>
    public class OuvinteTeste : MonoBehaviour
    {
        public Renderer lampada; public Light luz; float aceso; MaterialPropertyBlock b;
        void Awake() { b = new MaterialPropertyBlock(); }
        void OnEnable() { Ruido.Ouvido += Ouvir; }
        void OnDisable() { Ruido.Ouvido -= Ouvir; }
        void Ouvir(Vector3 p, float raio) { Vector3 d = p - transform.position; d.y = 0; if (d.magnitude <= raio) aceso = 1; }
        void Update()
        {
            aceso = Mathf.MoveTowards(aceso, 0, Time.deltaTime * 2); luz.intensity = aceso * 2.5f;
            b.SetColor("_EmissionColor", Color.Lerp(new Color(.03f, .05f, .05f), new Color(3, .35f, .1f), aceso)); lampada.SetPropertyBlock(b);
        }
    }
}
