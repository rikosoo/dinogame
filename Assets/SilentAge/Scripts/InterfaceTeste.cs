using Ninhada;
using UnityEngine;

namespace SilentAge
{
    /// <summary>Interface da area de teste. F1 liga e desliga a depuracao: aneis de som, placas e numeros.</summary>
    public class InterfaceTeste : MonoBehaviour
    {
        public Personagem dono; public Material linha; public bool depurar = true;
        class Anel { public LineRenderer l; public float raio, nasceu; }
        const int Pontos = 64; const float Vida = 1.1f; readonly Anel[] aneis = new Anel[10]; int prox; GUIStyle s; float ajuda = 14, fps = 60;

        void Awake()
        {
            for (int i = 0; i < aneis.Length; i++)
            {
                var g = new GameObject("Anel de som"); g.transform.SetParent(transform, false); var l = g.AddComponent<LineRenderer>(); l.sharedMaterial = linha; l.loop = true; l.useWorldSpace = true; l.positionCount = Pontos; l.widthMultiplier = .06f; l.enabled = false;
                l.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off; aneis[i] = new Anel { l = l, nasceu = -99 };
            }
        }
        void OnEnable() { Ruido.Ouvido += Som; } void OnDisable() { Ruido.Ouvido -= Som; }
        void Som(Vector3 p, float raio)
        {
            var a = aneis[prox]; prox = (prox + 1) % aneis.Length; a.raio = raio; a.nasceu = Time.time;
            for (int i = 0; i < Pontos; i++) { float w = i * Mathf.PI * 2 / Pontos; a.l.SetPosition(i, p + new Vector3(Mathf.Cos(w) * raio, .06f, Mathf.Sin(w) * raio)); }
        }
        void Update()
        {
            if (Entrada.Depurar) depurar = !depurar; ajuda -= Time.deltaTime; Ruido.Atenuar(Time.deltaTime);
            if (Time.unscaledDeltaTime > 0) fps = Mathf.Lerp(fps, 1 / Time.unscaledDeltaTime, .05f);
            foreach (var a in aneis)
            {
                float v = 1 - (Time.time - a.nasceu) / Vida; a.l.enabled = depurar && v > 0; if (!a.l.enabled) continue;
                var c = Color.Lerp(new Color(.4f, .9f, .7f), new Color(1, .25f, .1f), a.raio / 14); c.a = v; a.l.startColor = a.l.endColor = c;
            }
        }

        void Texto(Rect r, string t, int tam, TextAnchor a, Color c)
        {
            s.fontSize = tam; s.alignment = a; s.normal.textColor = new Color(0, 0, 0, c.a); GUI.Label(new Rect(r.x + 1.2f, r.y + 1.2f, r.width, r.height), t, s); s.normal.textColor = c; GUI.Label(r, t, s);
        }
        void OnGUI()
        {
            if (Event.current.type != EventType.Repaint) return;
            if (s == null) s = new GUIStyle(GUI.skin.label) { wordWrap = true };
            float k = Screen.height / 720f, W = Screen.width / k; GUI.matrix = Matrix4x4.Scale(new Vector3(k, k, 1)); var claro = new Color(.9f, .88f, .8f); var m = dono.Mov;
            if (m.Folego < .995f)
            {
                GUI.color = new Color(0, 0, 0, .5f); GUI.DrawTexture(new Rect(W / 2 - 70, 690, 140, 4), Texture2D.whiteTexture);
                GUI.color = m.Cansado ? new Color(.85f, .25f, .15f) : claro; GUI.DrawTexture(new Rect(W / 2 - 70, 690, 140 * m.Folego, 4), Texture2D.whiteTexture); GUI.color = Color.white;
            }
            if (dono.cam.Pausado) { Texto(new Rect(W / 2 - 300, 320, 600, 90), "PAUSADO\nEsc ou clique para voltar", 24, TextAnchor.UpperCenter, claro); return; }
            if (ajuda > 0) Texto(new Rect(W / 2 - 330, 560, 660, 90), "WASD andar    Shift correr    Ctrl/C agachar    Espaço pular\nV trocar câmera    F1 depuração    Esc pausa", 18, TextAnchor.UpperCenter, new Color(claro.r, claro.g, claro.b, Mathf.Clamp01(ajuda)));
            if (!depurar) return;
            string estado = !m.NoChao ? "no ar" : m.Agachado ? "agachado" : m.Correndo ? "correndo" : m.Velocidade > .25f ? "andando" : "parado";
            Texto(new Rect(16, 14, 420, 200), "Câmera: " + (dono.cam.PrimeiraPessoa ? "1ª pessoa" : "3ª pessoa") + "\nEstado: " + estado + "  " + m.Velocidade.ToString("0.0") + " m/s\nPiso: " + dono.Piso + "\nÚltimo som: alcance de " + dono.UltimoSom.ToString("0.0") + " m\nFôlego: " + (m.Folego * 100).ToString("0") + "%" + (m.Cansado ? " (cansado)" : "") + "\n" + fps.ToString("0") + " quadros/s", 16, TextAnchor.UpperLeft, claro);
            var cam = dono.cam.cam;
            foreach (var p in Placa.Todas)
            {
                Vector3 v = cam.WorldToScreenPoint(p.transform.position); float d = v.z; if (d < .5f || d > p.alcance) continue;
                Texto(new Rect(v.x / k - 130, 720 - v.y / k - 20, 260, 60), p.texto, 15, TextAnchor.UpperCenter, new Color(1, .85f, .5f, Mathf.Clamp01((p.alcance - d) / 3)));
            }
        }
    }
}
