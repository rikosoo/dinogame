using UnityEditor;
using UnityEngine;

namespace Ninhada.EditorNinhada
{
    /// <summary>Configura sozinho a importacao de modelos, texturas e sons da pasta Ninhada.</summary>
    public class Importador : AssetPostprocessor
    {
        const string Raiz = "Assets/Ninhada/";
        void OnPreprocessModel()
        {
            if (!assetPath.StartsWith(Raiz)) return; var m = (ModelImporter)assetImporter; bool c = assetPath.EndsWith("Criatura.fbx");
            m.animationType = c ? ModelImporterAnimationType.Legacy : ModelImporterAnimationType.None; m.importAnimation = c; m.importCameras = m.importLights = false; m.importTangents = ModelImporterTangents.CalculateMikk;
        }
        void OnPreprocessTexture()
        {
            if (!assetPath.StartsWith(Raiz)) return; var t = (TextureImporter)assetImporter; t.wrapMode = TextureWrapMode.Repeat; t.anisoLevel = 6;
            if (assetPath.EndsWith("_n.png")) t.textureType = TextureImporterType.NormalMap;
        }
    }
}
