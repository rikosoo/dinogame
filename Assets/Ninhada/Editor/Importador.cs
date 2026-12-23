using UnityEditor;
using UnityEngine;

namespace Ninhada.EditorNinhada
{
    /// <summary>Configura sozinho a importacao de modelos, texturas e sons do projeto.</summary>
    public class Importador : AssetPostprocessor
    {
        bool Nosso { get { return assetPath.StartsWith("Assets/Ninhada/") || assetPath.StartsWith("Assets/SilentAge/"); } }
        void OnPreprocessModel()
        {
            if (!Nosso) return; var m = (ModelImporter)assetImporter; bool c = assetPath.EndsWith("/Criatura.fbx") || assetPath.EndsWith("/Davi.fbx");
            m.animationType = c ? ModelImporterAnimationType.Legacy : ModelImporterAnimationType.None; m.importAnimation = c; m.importCameras = m.importLights = false; m.importTangents = ModelImporterTangents.CalculateMikk;
        }
        void OnPreprocessTexture()
        {
            if (!Nosso) return; var t = (TextureImporter)assetImporter; t.wrapMode = TextureWrapMode.Repeat; t.anisoLevel = 6;
            if (assetPath.EndsWith("_n.png")) t.textureType = TextureImporterType.NormalMap;
        }
    }
}
