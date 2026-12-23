using System.Collections.Generic;
using System.IO;
using System.Linq;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.AI;
using UnityEngine.Rendering;
using UnityEngine.SceneManagement;

namespace Ninhada.EditorNinhada
{
    /// <summary>Monta a cena inteira a partir da Planta. Roda sozinho na primeira vez que o projeto abre.</summary>
    [InitializeOnLoad]
    public static class Montador
    {
        const string Raiz = "Assets/Ninhada/", Cena = Raiz + "Scenes/Ninhada.unity", PastaMat = Raiz + "Materials/";
        static Dictionary<string, Material> mats;

        static Montador() { EditorApplication.delayCall += PrimeiraVez; }
        static void PrimeiraVez()
        {
            const string teste = SilentAge.EditorSilentAge.MontadorTeste.Cena;
            if ((File.Exists(Cena) && File.Exists(teste)) || EditorApplication.isPlayingOrWillChangePlaymode || Application.isBatchMode) return;
            if (EditorApplication.isCompiling || EditorApplication.isUpdating) { EditorApplication.delayCall += PrimeiraVez; return; }
            if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
            if (!File.Exists(Cena)) Montar();
            if (!File.Exists(teste)) SilentAge.EditorSilentAge.MontadorTeste.Montar();   // fica aberta por ultimo
        }
        [MenuItem("Ninhada/Montar cena (recria do zero)")]
        static void Menu()
        {
            if (File.Exists(Cena) && !EditorUtility.DisplayDialog("Ninhada", "Isto recria a cena Ninhada.unity e apaga mudanças feitas nela à mão.", "Recriar", "Cancelar")) return;
            if (EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) Montar();
        }

        static T Carregar<T>(string p, string raiz = Raiz) where T : Object
        {
            var a = AssetDatabase.LoadAssetAtPath<T>(raiz + p); if (!a) throw new FileNotFoundException("Arquivo não encontrado ou não importado: " + raiz + p); return a;
        }
        internal static AudioClip Som(string n) { return Carregar<AudioClip>("Audio/" + n + ".wav"); }

        /// <summary>Configuracoes do projeto e materiais em comum; as cenas novas tambem usam.</summary>
        internal static void Preparar()
        {
            Directory.CreateDirectory(PastaMat); AssetDatabase.Refresh();
            PlayerSettings.colorSpace = ColorSpace.Linear; PlayerSettings.productName = "The Silent Age"; QualitySettings.pixelLightCount = 8; QualitySettings.shadowDistance = 30;
            CriarMateriais();
        }
        internal static void RegistrarCena(string caminho, bool primeira)
        {
            var l = EditorBuildSettings.scenes.Where(x => x.path != caminho && File.Exists(x.path)).ToList(); l.Insert(primeira ? 0 : l.Count, new EditorBuildSettingsScene(caminho, true)); EditorBuildSettings.scenes = l.ToArray();
        }

        public static void Montar()
        {
            Directory.CreateDirectory(Raiz + "Scenes"); Preparar();
            var cena = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            RenderSettings.ambientMode = AmbientMode.Flat; RenderSettings.ambientLight = new Color(.022f, .026f, .028f); RenderSettings.skybox = null;
            RenderSettings.defaultReflectionMode = DefaultReflectionMode.Custom; RenderSettings.reflectionIntensity = 0;
            RenderSettings.fog = true; RenderSettings.fogMode = FogMode.ExponentialSquared; RenderSettings.fogDensity = .065f; RenderSettings.fogColor = new Color(.008f, .011f, .012f);

            var mundo = new GameObject("Mundo").transform; var nivel = Filho("Nivel", mundo); var soltos = Filho("Moveis", mundo);
            foreach (var b in Planta.Blocos()) CriarBloco(b, nivel);
            foreach (var o in Planta.Objetos())
            {
                var t = Modelo(o.modelo, o.pos, o.giro, nivel); t.localScale = Vector3.one * o.escala;
                if (o.colisor != Vector3.zero) { var c = t.gameObject.AddComponent<BoxCollider>(); c.size = o.colisor; c.center = Vector3.up * o.colisor.y / 2; }
                if (o.modelo == "Gerador") CriarGerador(t);
            }
            foreach (var p in Planta.Portas) CriarPorta(p, soltos);
            foreach (var l in Planta.Luzes) CriarLuz(l, soltos);

            var f = Modelo("Fusivel", Planta.PosFusivel, 0, soltos); f.gameObject.AddComponent<Fusivel>(); var fc = f.gameObject.AddComponent<BoxCollider>(); fc.size = new Vector3(.3f, .35f, .3f); fc.center = Vector3.up * .15f;
            var fl = Filho("Brilho", f).gameObject.AddComponent<Light>(); fl.transform.localPosition = Vector3.up * .25f; fl.color = new Color(1, .75f, .4f); fl.range = 1.6f; fl.intensity = .8f;
            var pn = Modelo("Painel", Planta.PosPainel, -90, soltos); pn.gameObject.AddComponent<PainelElevador>(); var pc = pn.gameObject.AddComponent<BoxCollider>(); pc.size = new Vector3(.4f, .6f, .2f); pc.center = Vector3.up * 1.3f;
            var grade = Modelo("Grade", new Vector3(-1.75f, 0, -.22f), 0, soltos);

            var jog = CriarJogador(mundo); var cri = CriarCriatura(mundo);
            var g = new GameObject("Jogo"); var j = g.AddComponent<Jogo>(); j.nivel = nivel; j.jogador = jog; j.criatura = cri; j.grade = grade;
            j.ambiente = Fonte(g, Som("ambiente_loop"), 0, .55f, true); j.perseguicao = Fonte(g, Som("perseguicao_loop"), 0, 0, true); j.efeitos = Fonte(g, null, 0, 1, false);
            j.radio = Som("radio_socorro"); j.item = Som("item"); j.impacto = Som("impacto"); j.elevador = Som("elevador");

            EditorSceneManager.SaveScene(cena, Cena);
            RegistrarCena(Cena, false); AssetDatabase.SaveAssets();
            Debug.Log("Ninhada: cena montada. Aperte Play.");
        }

        static Transform Filho(string n, Transform pai) { var t = new GameObject(n).transform; t.SetParent(pai, false); return t; }
        /// Invólucro com o modelo dentro: a rotacao de eixo do FBX fica no filho e nao atrapalha o giro.
        internal static Transform Modelo(string n, Vector3 pos, float giro, Transform pai, string raiz = Raiz)
        {
            var t = Filho(n, pai); t.localPosition = pos; t.localRotation = Quaternion.Euler(0, giro, 0);
            var m = (GameObject)PrefabUtility.InstantiatePrefab(Carregar<GameObject>("Models/" + n + ".fbx", raiz)); m.transform.SetParent(t, false);
            foreach (var r in m.GetComponentsInChildren<Renderer>()) r.sharedMaterials = r.sharedMaterials.Select(x => Achar(x ? x.name : "")).ToArray();
            return t;
        }
        internal static Material Achar(string n) { foreach (var k in mats.OrderByDescending(x => x.Key.Length)) if (n.StartsWith(k.Key)) return k.Value; Debug.LogWarning("Ninhada: material desconhecido '" + n + "'"); return mats["metal"]; }

        static void CriarMateriais()
        {
            mats = new Dictionary<string, Material>(); Color b = Color.white;
            Mat("concreto", b, 0, .25f, "concreto"); Mat("azulejo", b, 0, .55f, "azulejo"); Mat("metal", b, .35f, .4f, "metal"); Mat("pele", b, 0, .62f, "pele"); Mat("carne", b, 0, .72f, "carne");
            Mat("osso", new Color(.55f, .48f, .36f), 0, .6f); Mat("escuro", new Color(.12f, .12f, .13f), .4f, .4f); Mat("amarelo", new Color(.6f, .42f, .08f), 0, .35f); Mat("vermelho", new Color(.55f, .06f, .05f), 0, .5f);
            Mat("papel", new Color(.65f, .61f, .5f), 0, .1f); Mat("vidro", new Color(.30f, .42f, .38f), .1f, .9f); Mat("latao", new Color(.7f, .52f, .22f), .8f, .6f);
            var m = Mat("brilho", b, 0, .3f); m.EnableKeyword("_EMISSION"); m.globalIlluminationFlags = MaterialGlobalIlluminationFlags.None; m.SetColor("_EmissionColor", new Color(1, .85f, .6f)); EditorUtility.SetDirty(m);
        }
        internal static Material Mat(string n, Color cor, float metal, float liso, string tex = null)
        {
            string p = PastaMat + n + ".mat"; var m = AssetDatabase.LoadAssetAtPath<Material>(p); if (!m) { m = new Material(Shader.Find("Standard")); AssetDatabase.CreateAsset(m, p); }
            m.color = cor; m.SetFloat("_Metallic", metal); m.SetFloat("_Glossiness", liso);
            if (tex != null) { m.mainTexture = Carregar<Texture2D>("Textures/" + tex + ".png"); m.SetTexture("_BumpMap", Carregar<Texture2D>("Textures/" + tex + "_n.png")); m.EnableKeyword("_NORMALMAP"); }
            EditorUtility.SetDirty(m); mats[n] = m; return m;
        }

        internal static Transform CriarBloco(Bloco b, Transform pai)
        {
            var g = new GameObject(b.nome); g.transform.SetParent(pai, false); g.transform.localPosition = b.centro;
            g.AddComponent<MeshFilter>().sharedMesh = Cubo(b.centro, b.tamanho); g.AddComponent<MeshRenderer>().sharedMaterial = mats[b.material]; g.AddComponent<BoxCollider>().size = b.tamanho; return g.transform;
        }
        /// Caixa com UV em metros do mundo, para a textura nao esticar nem quebrar entre paredes.
        static Mesh Cubo(Vector3 c, Vector3 t)
        {
            var v = new List<Vector3>(); var n = new List<Vector3>(); var uv = new List<Vector2>(); var tri = new List<int>();
            foreach (var d in new[] { Vector3.right, Vector3.left, Vector3.up, Vector3.down, Vector3.forward, Vector3.back })
            {
                Vector3 u = Mathf.Abs(d.y) > .5f ? Vector3.right : Vector3.up, w = Vector3.Cross(d, u); int i = v.Count;
                foreach (var s in new[] { new Vector2(-1, -1), new Vector2(1, -1), new Vector2(1, 1), new Vector2(-1, 1) })
                {
                    var p = Vector3.Scale(d + u * s.x + w * s.y, t) / 2; v.Add(p); n.Add(d); var q = p + c;
                    uv.Add((Mathf.Abs(d.y) > .5f ? new Vector2(q.x, q.z) : Mathf.Abs(d.x) > .5f ? new Vector2(q.z, q.y) : new Vector2(q.x, q.y)) / 2.4f);
                }
                tri.AddRange(new[] { i, i + 1, i + 2, i, i + 2, i + 3 });
            }
            var m = new Mesh { name = "Bloco" }; m.SetVertices(v); m.SetNormals(n); m.SetUVs(0, uv); m.SetTriangles(tri, 0); m.RecalculateTangents(); m.RecalculateBounds(); return m;
        }

        internal static AudioSource Fonte(GameObject g, AudioClip c, float espacial, float vol, bool loop, float max = 25)
        {
            var a = g.AddComponent<AudioSource>(); a.clip = c; a.spatialBlend = espacial; a.volume = vol; a.loop = loop; a.playOnAwake = loop; a.rolloffMode = AudioRolloffMode.Linear; a.minDistance = 1.5f; a.maxDistance = max; a.dopplerLevel = 0; return a;
        }
        static void CriarPorta(PortaInfo p, Transform pai)
        {
            var raiz = Filho("Porta", pai); raiz.localPosition = new Vector3(p.x, 0, p.z); raiz.localRotation = Quaternion.Euler(0, -90, 0);   // X local = +Z do mundo
            var folha = Filho("Folha", raiz); folha.localPosition = new Vector3(-Planta.PortaL / 2, 0, 0);
            var vis = Modelo("Porta", new Vector3(Planta.PortaL / 2, 0, 0), 0, folha); var c = vis.gameObject.AddComponent<BoxCollider>(); c.size = new Vector3(1.56f, 2.32f, .1f); c.center = Vector3.up * 1.18f;
            var s = raiz.gameObject.AddComponent<Porta>(); s.folha = folha; s.anguloAberta = 95 * p.abre; s.som = Fonte(raiz.gameObject, Som("porta"), 1, .9f, false);
        }
        static void CriarLuz(LuzInfo l, Transform pai)
        {
            var t = Modelo("Luminaria", l.pos, 90, pai); var lt = Filho("Luz", t).gameObject.AddComponent<Light>(); lt.transform.localPosition = Vector3.down * .35f;
            lt.type = LightType.Point; lt.color = l.cor; lt.intensity = l.forca; lt.range = l.alcance; lt.shadows = LightShadows.Soft;
            var f = t.gameObject.AddComponent<LuzFraca>(); f.luz = lt; f.falha = l.falha; f.corEmissao = l.cor; f.tubo = t.GetComponentInChildren<MeshRenderer>(); f.tubo.shadowCastingMode = ShadowCastingMode.Off;
        }
        static void CriarGerador(Transform t)
        {
            var g = t.gameObject.AddComponent<Gerador>(); g.motor = Fonte(t.gameObject, Som("gerador_loop"), 1, .6f, true, 22); g.motor.playOnAwake = false; g.partida = Fonte(t.gameObject, Som("gerador_liga"), 1, 1, false, 40);
        }
        static Jogador CriarJogador(Transform pai)
        {
            var t = Filho("Jogador", pai); t.localPosition = Planta.InicioJogador; var cc = t.gameObject.AddComponent<CharacterController>(); cc.height = 1.75f; cc.radius = .28f; cc.center = Vector3.up * .875f; cc.stepOffset = .25f;
            var c = Filho("Camera", t); c.gameObject.tag = "MainCamera"; c.localPosition = Vector3.up * 1.65f; var cam = c.gameObject.AddComponent<Camera>(); cam.nearClipPlane = .04f; cam.farClipPlane = 60; cam.fieldOfView = 68; cam.backgroundColor = Color.black; cam.clearFlags = CameraClearFlags.SolidColor; c.gameObject.AddComponent<AudioListener>();
            var mao = Filho("Mao", c); mao.localPosition = new Vector3(.24f, -.23f, .42f); var lan = Modelo("Lanterna", Vector3.zero, 0, mao); foreach (var r in lan.GetComponentsInChildren<Renderer>()) r.shadowCastingMode = ShadowCastingMode.Off;
            var l = Filho("Facho", mao).gameObject.AddComponent<Light>(); l.transform.localPosition = Vector3.forward * .18f; l.type = LightType.Spot; l.spotAngle = 58; l.range = 19; l.intensity = 2.6f; l.color = new Color(1, .93f, .78f); l.shadows = LightShadows.Soft; l.renderMode = LightRenderMode.ForcePixel; l.shadowNearPlane = .2f;
            var j = t.gameObject.AddComponent<Jogador>(); j.cam = cam; j.mao = mao; j.facho = l; j.sons = Fonte(t.gameObject, null, 0, 1, false); j.manivela = Fonte(t.gameObject, Som("manivela"), 0, .5f, true); j.manivela.playOnAwake = false; j.coracao = Fonte(t.gameObject, Som("coracao"), 0, 0, true);
            j.passos = new[] { Som("passo1"), Som("passo2"), Som("passo3"), Som("passo4") }; j.clique = Som("clique"); return j;
        }
        static Criatura CriarCriatura(Transform pai)
        {
            var t = Modelo("Criatura", Planta.InicioCriatura, 120, pai); foreach (var r in t.GetComponentsInChildren<SkinnedMeshRenderer>()) r.updateWhenOffscreen = true;
            var a = t.gameObject.AddComponent<NavMeshAgent>(); a.radius = .35f; a.height = 1.9f; a.angularSpeed = 360; a.stoppingDistance = .2f; a.enabled = false;
            var c = t.gameObject.AddComponent<Criatura>(); c.anim = t.GetComponentInChildren<Animation>(); if (!c.anim) throw new System.Exception("Ninhada: Criatura.fbx foi importada sem animação Legacy. Clique com o direito nela > Reimport e use o menu Ninhada > Montar cena.");
            c.voz = Fonte(t.gameObject, null, 1, 1, false, 32); c.corpo = Fonte(t.gameObject, null, 1, 1, false, 18); c.vozImitada = Som("voz_imitada"); c.grito = Som("grito"); c.estalo = Som("estalo"); c.respiro = Som("respiro"); c.garras = new[] { Som("garra1"), Som("garra2"), Som("garra3") }; return c;
        }
    }
}
