using UnityEngine;
#if ENABLE_INPUT_SYSTEM && !ENABLE_LEGACY_INPUT_MANAGER
using UnityEngine.InputSystem;
#endif

namespace Ninhada
{
    /// <summary>Teclado e mouse. Funciona com o sistema de entrada antigo ou com o novo.</summary>
    public static class Entrada
    {
#if ENABLE_INPUT_SYSTEM && !ENABLE_LEGACY_INPUT_MANAGER
        static bool S(Key k) { return Keyboard.current != null && Keyboard.current[k].isPressed; }
        static bool A(Key k) { return Keyboard.current != null && Keyboard.current[k].wasPressedThisFrame; }
        public static Vector2 Mover { get { return new Vector2((S(Key.D) ? 1 : 0) - (S(Key.A) ? 1 : 0), (S(Key.W) ? 1 : 0) - (S(Key.S) ? 1 : 0)); } }
        public static Vector2 Olhar { get { return Mouse.current == null ? Vector2.zero : Mouse.current.delta.ReadValue() * .05f; } }
        public static bool Correr { get { return S(Key.LeftShift); } }
        public static bool Agachar { get { return S(Key.LeftCtrl) || S(Key.C); } }
        public static bool Manivela { get { return S(Key.R); } }
        public static bool Usar { get { return S(Key.E); } }
        public static bool UsarAgora { get { return A(Key.E); } }
        public static bool Lanterna { get { return A(Key.F); } }
        public static bool Reiniciar { get { return A(Key.R); } }
        public static bool Pausa { get { return A(Key.Escape); } }
        public static bool Saltar { get { return A(Key.Space); } }
        public static bool TrocarCamera { get { return A(Key.V); } }
        public static bool Depurar { get { return A(Key.F1); } }
        public static bool Clique { get { return Mouse.current != null && Mouse.current.leftButton.wasPressedThisFrame; } }
#else
        public static Vector2 Mover { get { return new Vector2((Input.GetKey(KeyCode.D) ? 1 : 0) - (Input.GetKey(KeyCode.A) ? 1 : 0), (Input.GetKey(KeyCode.W) ? 1 : 0) - (Input.GetKey(KeyCode.S) ? 1 : 0)); } }
        public static Vector2 Olhar { get { return new Vector2(Input.GetAxisRaw("Mouse X"), Input.GetAxisRaw("Mouse Y")); } }
        public static bool Correr { get { return Input.GetKey(KeyCode.LeftShift); } }
        public static bool Agachar { get { return Input.GetKey(KeyCode.LeftControl) || Input.GetKey(KeyCode.C); } }
        public static bool Manivela { get { return Input.GetKey(KeyCode.R); } }
        public static bool Usar { get { return Input.GetKey(KeyCode.E); } }
        public static bool UsarAgora { get { return Input.GetKeyDown(KeyCode.E); } }
        public static bool Lanterna { get { return Input.GetKeyDown(KeyCode.F); } }
        public static bool Reiniciar { get { return Input.GetKeyDown(KeyCode.R); } }
        public static bool Pausa { get { return Input.GetKeyDown(KeyCode.Escape); } }
        public static bool Saltar { get { return Input.GetKeyDown(KeyCode.Space); } }
        public static bool TrocarCamera { get { return Input.GetKeyDown(KeyCode.V); } }
        public static bool Depurar { get { return Input.GetKeyDown(KeyCode.F1); } }
        public static bool Clique { get { return Input.GetMouseButtonDown(0); } }
#endif
    }
}
