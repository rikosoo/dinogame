using System.Collections.Generic;
using UnityEngine;

namespace SilentAge
{
    /// <summary>Texto flutuante, visivel so no modo de depuracao.</summary>
    public class Placa : MonoBehaviour
    {
        public static readonly List<Placa> Todas = new List<Placa>(); public string texto; public float alcance = 14;
        void OnEnable() { Todas.Add(this); } void OnDisable() { Todas.Remove(this); }
    }
}
