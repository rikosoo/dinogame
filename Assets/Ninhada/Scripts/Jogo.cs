using System.Collections;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.AI;
using UnityEngine.SceneManagement;

namespace Ninhada
{
    /// <summary>Regras da partida, trilha, NavMesh e interface.</summary>
    public class Jogo : MonoBehaviour
    {
        public static Jogo I { get; private set; }
        public Transform nivel; public Jogador jogador; public Criatura criatura; public Transform grade;
        public AudioSource ambiente, perseguicao, efeitos; public AudioClip radio, item, impacto, elevador;
        public float segundosAteAcordar = 75;

        public bool TemFusivel { get; private set; }
        public bool TemEnergia { get; private set; }
        enum Fase { Jogando, Morto, Fugiu } Fase fase;
        string objetivo = "Encontre um fusível para o gerador", legenda; float fimLegenda, preto = 1, alvoPreto, inicio, fimAjuda; bool telaFinal, pausado;
        NavMeshDataInstance nav; Texture2D vinheta, branco; GUIStyle texto, grande;

        void Awake()
        {
            I = this; Time.timeScale = 1; AudioListener.pause = false; AudioListener.volume = 1; Ruido.Zerar(); inicio = Time.time; fimAjuda = Time.time + 16;
            CriarNavMesh(); CriarTexturas();
        }
        void OnDestroy() { nav.Remove(); if (I == this) I = null; }

        void CriarNavMesh()
        {
            Physics.SyncTransforms(); var fontes = new List<NavMeshBuildSource>();
            NavMeshBuilder.CollectSources(nivel, ~0, NavMeshCollectGeometry.PhysicsColliders, 0, new List<NavMeshBuildMarkup>(), fontes);
            var s = NavMesh.GetSettingsByIndex(0); s.agentRadius = .35f; s.agentHeight = 1.9f; s.agentClimb = .25f; s.overrideVoxelSize = true; s.voxelSize = .08f;
            var dados = NavMeshBuilder.BuildNavMeshData(s, fontes, new Bounds(new Vector3(0, 1, 14), new Vector3(30, 5, 40)), Vector3.zero, Quaternion.identity);
            nav = NavMesh.AddNavMeshData(dados);
        }

        IEnumerator Start()
        {
            criatura.Iniciar(jogador);
            yield return new WaitForSeconds(2.5f);
            if (fase != Fase.Jogando) yield break;
            efeitos.PlayOneShot(radio, .55f); Legenda("[rádio] — Socorro. Tem alguém aí? Eu estou aqui embaixo.", 5.5f);
        }

        void Update()
        {
            preto = Mathf.MoveTowards(preto, alvoPreto, Time.unscaledDeltaTime * (alvoPreto > 0 ? 3 : .5f));
            if (fase != Fase.Jogando) { perseguicao.volume = Mathf.MoveTowards(perseguicao.volume, 0, Time.deltaTime); if (telaFinal && Entrada.Reiniciar) SceneManager.LoadScene(SceneManager.GetActiveScene().buildIndex < 0 ? 0 : SceneManager.GetActiveScene().buildIndex); return; }
            if (Entrada.Pausa) Pausar(!pausado); else if (pausado && Entrada.Clique) Pausar(false);
            if (Time.time - inicio > segundosAteAcordar) criatura.Acordar();
            bool caca = criatura.Atual == Criatura.Estado.Cacando;
            perseguicao.volume = Mathf.MoveTowards(perseguicao.volume, caca ? .75f : 0, Time.deltaTime * (caca ? 2.5f : .35f));
            float perto = Mathf.InverseLerp(12, 2, Vector3.Distance(criatura.transform.position, jogador.transform.position));
            jogador.coracao.volume = perto * .9f; jogador.coracao.pitch = 1 + perto * .7f;
        }
        void Pausar(bool p)
        {
            pausado = p; Time.timeScale = p ? 0 : 1; AudioListener.pause = p; Cursor.visible = p; Cursor.lockState = p ? CursorLockMode.None : CursorLockMode.Locked;
        }

        public void Legenda(string t, float s) { legenda = t; fimLegenda = Time.time + s; }
        public void PegouFusivel() { TemFusivel = true; objetivo = "Leve o fusível até a sala do gerador"; efeitos.PlayOneShot(item, .7f); criatura.Acordar(); }
        public void LigouGerador()
        {
            TemEnergia = true; objetivo = "VOLTE PARA O ELEVADOR"; Legenda("Ela ouviu.", 3.5f);
            foreach (var l in nivel.parent.GetComponentsInChildren<LuzFraca>()) l.Emergencia();
        }
        public bool Morrer() { if (fase != Fase.Jogando) return false; fase = Fase.Morto; jogador.Preso = true; StartCoroutine(FimMorte()); return true; }
        IEnumerator FimMorte() { yield return new WaitForSeconds(1.35f); alvoPreto = 1; preto = 1; efeitos.PlayOneShot(impacto, 1); yield return new WaitForSeconds(1.6f); telaFinal = true; }
        public void Fugir() { if (fase != Fase.Jogando) return; fase = Fase.Fugiu; StartCoroutine(FimFuga()); }
        IEnumerator FimFuga()
        {
            jogador.Preso = true; efeitos.PlayOneShot(elevador, .9f); objetivo = null; Vector3 a = grade.localPosition, b = new Vector3(0, a.y, a.z);
            for (float t = 0; t < 1.1f; t += Time.deltaTime) { grade.localPosition = Vector3.Lerp(a, b, Mathf.SmoothStep(0, 1, t / 1.1f)); yield return null; }
            grade.localPosition = b; yield return new WaitForSeconds(2.6f); alvoPreto = 1; yield return new WaitForSeconds(1.6f);
            efeitos.PlayOneShot(radio, .8f); telaFinal = true;
        }

        // ---------- interface ----------
        void CriarTexturas()
        {
            branco = Texture2D.whiteTexture; const int n = 128; vinheta = new Texture2D(n, n, TextureFormat.RGBA32, false) { wrapMode = TextureWrapMode.Clamp };
            for (int y = 0; y < n; y++) for (int x = 0; x < n; x++) { float d = new Vector2(x / (n - 1f) - .5f, y / (n - 1f) - .5f).magnitude * 1.41f; vinheta.SetPixel(x, y, new Color(0, 0, 0, Mathf.SmoothStep(0, .92f, Mathf.InverseLerp(.35f, 1, d)))); }
            vinheta.Apply();
        }
        void Caixa(Rect r, Color c) { GUI.color = c; GUI.DrawTexture(r, branco); GUI.color = Color.white; }
        void Escrever(string t, float x, float y, float w, GUIStyle s, Color c) { s.normal.textColor = new Color(0, 0, 0, c.a); GUI.Label(new Rect(x + 1.5f, y + 1.5f, w, 200), t, s); s.normal.textColor = c; GUI.Label(new Rect(x, y, w, 200), t, s); }
        void OnGUI()
        {
            if (texto == null) { texto = new GUIStyle(GUI.skin.label) { fontSize = 20, alignment = TextAnchor.UpperCenter, wordWrap = true }; grande = new GUIStyle(texto) { fontSize = 44, fontStyle = FontStyle.Bold }; }
            float k = Screen.height / 720f, W = Screen.width / k; GUI.matrix = Matrix4x4.Scale(new Vector3(k, k, 1)); var claro = new Color(.85f, .83f, .76f, .95f);
            GUI.DrawTexture(new Rect(0, 0, W, 720), vinheta);
            if (fase == Fase.Jogando)
            {
                Caixa(new Rect(W / 2 - 1.5f, 358.5f, 3, 3), new Color(1, 1, 1, .5f));
                if (jogador.Dica != null) Escrever(jogador.Dica, W / 2 - 250, 390, 500, texto, claro);
                if (jogador.Progresso > 0) { Caixa(new Rect(W / 2 - 80, 425, 160, 6), new Color(0, 0, 0, .7f)); Caixa(new Rect(W / 2 - 80, 425, 160 * jogador.Progresso, 6), claro); }
                Escrever(objetivo, W / 2 - 300, 22, 600, texto, claro);
                Barra(24, 684, "LUZ", jogador.Bateria, jogador.Bateria < .2f ? new Color(.8f, .15f, .1f) : new Color(.85f, .75f, .45f));
                Barra(24, 660, "FÔLEGO", jogador.Folego, new Color(.5f, .65f, .6f));
                Barra(24, 636, "BARULHO", Ruido.Nivel, Color.Lerp(new Color(.6f, .6f, .6f), new Color(.9f, .1f, .05f), Ruido.Nivel));
                if (Time.time < fimAjuda) Escrever("WASD andar   Shift correr   Ctrl/C agachar\nF lanterna   segure R manivela   E usar   Esc pausa\n\nEla não enxerga. Ela escuta.", W / 2 - 300, 180, 600, texto, new Color(claro.r, claro.g, claro.b, Mathf.Clamp01(fimAjuda - Time.time)));
            }
            if (legenda != null && Time.time < fimLegenda && fase == Fase.Jogando) Escrever(legenda, W / 2 - 350, 590, 700, texto, claro);
            if (preto > 0) Caixa(new Rect(0, 0, W, 720), new Color(0, 0, 0, preto));
            if (pausado) { Caixa(new Rect(0, 0, W, 720), new Color(0, 0, 0, .7f)); Escrever("PAUSADO", W / 2 - 300, 300, 600, grande, claro); Escrever("Esc ou clique para voltar", W / 2 - 300, 365, 600, texto, claro); }
            if (telaFinal)
            {
                bool m = fase == Fase.Morto;
                Escrever(m ? "ELA TE LEVOU PARA O NINHO" : "VOCÊ SUBIU", W / 2 - 450, 270, 900, grande, m ? new Color(.65f, .06f, .04f) : claro);
                Escrever(m ? "Você ainda está vivo. Esse é o problema." : "O rádio continua chamando. Desta vez, a voz é a sua.", W / 2 - 350, 345, 700, texto, claro);
                Escrever("[R] Recomeçar", W / 2 - 300, 430, 600, texto, claro);
            }
        }
        void Barra(float x, float y, string n, float v, Color c)
        {
            texto.alignment = TextAnchor.UpperLeft; texto.fontSize = 12; Escrever(n, x, y - 5, 80, texto, new Color(.8f, .8f, .75f, .7f)); texto.alignment = TextAnchor.UpperCenter; texto.fontSize = 20;
            Caixa(new Rect(x + 72, y, 130, 7), new Color(0, 0, 0, .6f)); Caixa(new Rect(x + 72, y, 130 * Mathf.Clamp01(v), 7), c);
        }
    }
}
