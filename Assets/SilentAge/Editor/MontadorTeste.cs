using System.IO;
using System.Linq;
using Ninhada.EditorNinhada;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.SceneManagement;

namespace SilentAge.EditorSilentAge
{
    /// <summary>Monta a area de teste do jogador (etapa 1).</summary>
    public static class MontadorTeste
    {
        public const string Raiz = "Assets/SilentAge/", Cena = Raiz + "Scenes/AreaDeTeste.unity";
        static Transform mundo;

        [MenuItem("Silent Age/Montar área de teste (recria do zero)")]
        static void Menu()
        {
            if (File.Exists(Cena) && !EditorUtility.DisplayDialog("Silent Age", "Isto recria a cena AreaDeTeste.unity e apaga mudanças feitas nela à mão.", "Recriar", "Cancelar")) return;
            if (EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) Montar();
        }

        public static void Montar()
        {
            Directory.CreateDirectory(Raiz + "Scenes"); Montador.Preparar(); Materiais();
            var cena = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single); mundo = new GameObject("Mundo").transform;
            RenderSettings.ambientMode = AmbientMode.Flat; RenderSettings.ambientLight = new Color(.20f, .23f, .25f); RenderSettings.skybox = null; RenderSettings.defaultReflectionMode = DefaultReflectionMode.Custom; RenderSettings.reflectionIntensity = 0;
            RenderSettings.fog = true; RenderSettings.fogMode = FogMode.ExponentialSquared; RenderSettings.fogDensity = .024f; var nevoa = new Color(.40f, .45f, .46f); RenderSettings.fogColor = nevoa;
            var sol = new GameObject("Sol").AddComponent<Light>(); sol.type = LightType.Directional; sol.transform.rotation = Quaternion.Euler(24, -52, 0); sol.color = new Color(1, .80f, .60f); sol.intensity = .95f; sol.shadows = LightShadows.Soft;

            Bloco("Chao", 0, -.25f, 0, 80, .5f, 80, "mato");
            // pistas de som, a direita: caminhe em cada piso e veja o alcance mudar
            Piso("Folhas secas", 1.5f, 9, "carpete"); Piso("Lama", .7f, 12.2f, "lama"); Piso("Concreto", 1.1f, 15.4f, "concreto"); Piso("Chapa de metal", 1.8f, 18.6f, "metal");
            // ouvintes a 2, 5, 10 e 15 m do circulo marcado, a esquerda
            Bloco("Marca", -8, .01f, -4, 1, .03f, 1, "amarelo"); Placa("Fique aqui e ande no lugar:\nos postes acendem se ouvirem você", -8, 1.9f, -4);
            foreach (int d in new[] { 2, 5, 10, 15 }) Ouvinte(-8, -4 + d, d);
            // pulo
            Placa("Pulo: 0,3 / 0,6 / 1,2 m\n(o último não alcança)", 0, 2.4f, 9); Bloco("Caixa baixa", -2, .15f, 9, 1.4f, .3f, 1.4f, "concreto"); Bloco("Caixa media", 0, .3f, 9, 1.4f, .6f, 1.4f, "concreto"); Bloco("Caixa alta", 2, .6f, 9, 1.4f, 1.2f, 1.4f, "concreto");
            // tunel de 1,35 m: so agachado; nao da para levantar dentro
            Placa("Túnel: agache", 0, 2.2f, 13); Bloco("Tunel E", -1, .675f, 16, .3f, 1.35f, 6, "concreto"); Bloco("Tunel D", 1, .675f, 16, .3f, 1.35f, 6, "concreto"); Bloco("Tunel teto", 0, 1.45f, 16, 2.3f, .2f, 6, "concreto");
            // escada, plataforma e rampa
            Placa("Escada, queda e rampa", -9, 4, 20); for (int i = 0; i < 12; i++) Bloco("Degrau", -9, .1f * (i + 1), 17.15f + i * .3f, 2.4f, .2f * (i + 1), .3f, "concreto");
            Bloco("Plataforma", -9, 1.2f, 22.6f, 2.4f, 2.4f, 4, "concreto");
            var rampa = Bloco("Rampa", -12.95f, 1.095f, 22.6f, 6, .2f, 3, "metal"); rampa.localRotation = Quaternion.Euler(0, 0, 23.6f);
            // corredor e sala para a camera
            Placa("Câmera: corredor de 1,4 m e sala fechada", 0, 2.6f, -9); Bloco("Corredor E", -.85f, 1.5f, -14, .3f, 3, 8, "concreto"); Bloco("Corredor D", .85f, 1.5f, -14, .3f, 3, 8, "concreto"); Bloco("Corredor teto", 0, 3.1f, -14, 2, .2f, 8, "concreto");
            Bloco("Sala fundo", 0, 1.5f, -24, 6, 3, .3f, "azulejo"); Bloco("Sala E", -3, 1.5f, -21, .3f, 3, 6, "azulejo"); Bloco("Sala D", 3, 1.5f, -21, .3f, 3, 6, "azulejo"); Bloco("Sala frente E", -1.9f, 1.5f, -18, 2.2f, 3, .3f, "azulejo"); Bloco("Sala frente D", 1.9f, 1.5f, -18, 2.2f, 3, .3f, "azulejo"); Bloco("Sala teto", 0, 3.1f, -21, 6.3f, .2f, 6.3f, "concreto"); Bloco("Coluna", 1.2f, 1.5f, -21.5f, .5f, 3, .5f, "metal");
            var lz = new GameObject("Luz da sala").AddComponent<Light>(); lz.transform.SetParent(mundo); lz.transform.position = new Vector3(-1, 2.6f, -21); lz.range = 8; lz.intensity = 1.1f; lz.color = new Color(1, .75f, .45f); lz.shadows = LightShadows.Soft;
            // troncos, para testar a camera entre obstaculos
            var rng = new System.Random(5); for (int i = 0; i < 46; i++)
            {
                float a = (float)(rng.NextDouble() * Mathf.PI * 2), r = 28 + (float)rng.NextDouble() * 10, h = 9 + (float)rng.NextDouble() * 6, g = .5f + (float)rng.NextDouble() * .5f;
                var t = GameObject.CreatePrimitive(PrimitiveType.Cylinder); t.name = "Tronco"; t.transform.SetParent(mundo); t.transform.position = new Vector3(Mathf.Cos(a) * r, h / 2 - .2f, Mathf.Sin(a) * r); t.transform.localScale = new Vector3(g, h / 2, g); t.transform.rotation = Quaternion.Euler((float)rng.NextDouble() * 8 - 4, 0, (float)rng.NextDouble() * 8 - 4); t.GetComponent<Renderer>().sharedMaterial = Montador.Achar("davi_couro");
            }
            foreach (var q in new[] { new Vector4(0, 40, 80, .5f), new Vector4(0, -40, 80, .5f), new Vector4(40, 0, .5f, 80), new Vector4(-40, 0, .5f, 80) })
            { var b = new GameObject("Limite").AddComponent<BoxCollider>(); b.transform.SetParent(mundo); b.transform.position = new Vector3(q.x, 5, q.y); b.size = new Vector3(q.z, 12, q.w); }

            Jogador(nevoa); EditorSceneManager.SaveScene(cena, Cena); Montador.RegistrarCena(Cena, true); AssetDatabase.SaveAssets(); Debug.Log("Silent Age: área de teste montada. Aperte Play.");
        }

        static void Materiais()
        {
            Montador.Mat("mato", Color.white, 0, .15f, "mato"); Montador.Mat("lama", new Color(.55f, .45f, .38f), 0, .8f, "mato"); Montador.Mat("carpete", new Color(1.3f, .85f, .45f), 0, .05f, "mato");
            Montador.Mat("davi_jaqueta", new Color(.27f, .31f, .23f), 0, .2f); Montador.Mat("davi_calca", new Color(.25f, .23f, .21f), 0, .1f); Montador.Mat("davi_pele", new Color(.66f, .50f, .41f), 0, .4f); Montador.Mat("davi_cabelo", new Color(.11f, .09f, .08f), 0, .25f);
            Montador.Mat("davi_couro", new Color(.25f, .17f, .12f), 0, .35f); Montador.Mat("davi_mochila", new Color(.40f, .33f, .24f), 0, .15f); Montador.Mat("davi_gorro", new Color(.36f, .17f, .15f), 0, .05f); Montador.Mat("davi_metal", new Color(.45f, .45f, .45f), .7f, .5f);
            string p = Raiz + "Materials/linha.mat"; Directory.CreateDirectory(Raiz + "Materials"); AssetDatabase.Refresh(); if (!AssetDatabase.LoadAssetAtPath<Material>(p)) AssetDatabase.CreateAsset(new Material(Shader.Find("Sprites/Default")), p);
        }
        static Transform Bloco(string n, float x, float y, float z, float lx, float ly, float lz, string mat) { return Montador.CriarBloco(new Ninhada.Bloco { nome = n, centro = new Vector3(x, y, z), tamanho = new Vector3(lx, ly, lz), material = mat }, mundo); }
        static void Placa(string t, float x, float y, float z, float alcance = 14) { var p = new GameObject("Placa").AddComponent<Placa>(); p.transform.SetParent(mundo); p.transform.position = new Vector3(x, y, z); p.texto = t; p.alcance = alcance; }
        static void Piso(string n, float k, float x, string mat) { var s = Bloco("Piso " + n, x, .02f, 0, 3, .05f, 14, mat).gameObject.AddComponent<Superficie>(); s.nome = n; s.multiplicador = k; Placa(n + "\nsom x" + k.ToString("0.0"), x, 1.5f, -6); }
        static void Ouvinte(float x, float z, int d)
        {
            var o = Bloco("Ouvinte " + d + " m", x, .75f, z, .1f, 1.5f, .1f, "escuro").gameObject; var l = GameObject.CreatePrimitive(PrimitiveType.Sphere); Object.DestroyImmediate(l.GetComponent<Collider>()); l.transform.SetParent(o.transform); l.transform.position = new Vector3(x, 1.6f, z); l.transform.localScale = Vector3.one * .28f; l.GetComponent<Renderer>().sharedMaterial = Montador.Achar("brilho");
            var u = o.AddComponent<OuvinteTeste>(); u.lampada = l.GetComponent<Renderer>(); u.luz = l.AddComponent<Light>(); u.luz.range = 3; u.luz.color = new Color(1, .4f, .15f); u.luz.intensity = 0; Placa(d + " m", x, 2.1f, z, 22);
        }
        static void Jogador(Color fundo)
        {
            var t = new GameObject("Davi").transform; t.position = new Vector3(0, .05f, 0);
            var cc = t.gameObject.AddComponent<CharacterController>(); cc.height = 1.78f; cc.radius = .28f; cc.center = Vector3.up * .89f; cc.stepOffset = .3f; cc.slopeLimit = 48; cc.skinWidth = .03f;
            var corpo = Montador.Modelo("Davi", Vector3.down * .03f, 0, t, Raiz); foreach (var x in t.GetComponentsInChildren<Transform>()) x.gameObject.layer = Personagem.Camada;
            var rs = corpo.GetComponentsInChildren<SkinnedMeshRenderer>(); foreach (var r in rs) r.updateWhenOffscreen = true;
            var p = t.gameObject.AddComponent<Personagem>(); p.som = Montador.Fonte(t.gameObject, null, 0, 1, false); p.passos = Enumerable.Range(1, 4).Select(i => Montador.Som("passo" + i)).ToArray(); p.queda = Montador.Som("passo1");
            var a = t.gameObject.AddComponent<AnimadorPersonagem>(); a.dono = p; a.anim = corpo.GetComponentInChildren<Animation>(); if (!a.anim) throw new System.Exception("Silent Age: Davi.fbx foi importado sem animação Legacy. Clique com o direito nele > Reimport e use o menu Silent Age > Montar área de teste."); a.anim.playAutomatically = false;
            var c = new GameObject("Camera"); c.tag = "MainCamera"; var cam = c.AddComponent<Camera>(); cam.nearClipPlane = .05f; cam.farClipPlane = 140; cam.clearFlags = CameraClearFlags.SolidColor; cam.backgroundColor = fundo; c.transform.position = new Vector3(.5f, 1.9f, -2.7f); c.AddComponent<AudioListener>();
            var j = c.AddComponent<CameraJogador>(); j.dono = p; j.cam = cam; j.corpo = rs; p.cam = j;
            var i2 = new GameObject("Interface").AddComponent<InterfaceTeste>(); i2.dono = p; i2.linha = AssetDatabase.LoadAssetAtPath<Material>(Raiz + "Materials/linha.mat");
        }
    }
}
