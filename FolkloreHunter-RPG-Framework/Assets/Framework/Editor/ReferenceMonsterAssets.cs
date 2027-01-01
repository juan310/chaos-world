using System.IO;
using UnityEditor;
using UnityEngine;
public static class ReferenceMonsterAssets {
 public static void Prepare() {
  AssetDatabase.Refresh();
  foreach(var name in new[]{"Thornback","Mirejaw"}) {
   string path="Assets/Resources/Monsters/"+name+".mat";
   var material=AssetDatabase.LoadAssetAtPath<Material>(path);
   if(!material){material=new Material(Shader.Find("Standard"));material.name=name+" PBR";AssetDatabase.CreateAsset(material,path);}
   material.color=Color.white;
   material.mainTexture=AssetDatabase.LoadAssetAtPath<Texture2D>("Assets/Resources/Monsters/"+name+"_basecolor.jpg");
   material.SetTexture("_BumpMap",AssetDatabase.LoadAssetAtPath<Texture2D>("Assets/Resources/Monsters/"+name+"_normal.png"));
   material.SetTexture("_MetallicGlossMap",AssetDatabase.LoadAssetAtPath<Texture2D>("Assets/Resources/Monsters/"+name+"_metallic.png"));
   material.EnableKeyword("_NORMALMAP");material.EnableKeyword("_METALLICGLOSSMAP");material.SetFloat("_BumpScale",.75f);material.SetFloat("_GlossMapScale",.85f);
   EditorUtility.SetDirty(material);
   var model=AssetDatabase.LoadAssetAtPath<GameObject>("Assets/Resources/Models/"+name+".fbx");
   if(!model||model.GetComponentsInChildren<SkinnedMeshRenderer>().Length==0)throw new System.Exception(name+" skinned model missing");
   if(!material.mainTexture)throw new System.Exception(name+" source textures missing");
   var clips=AssetDatabase.LoadAllAssetsAtPath("Assets/Resources/Models/"+name+".fbx");
   int n=0;foreach(var c in clips)if(c is AnimationClip clip&&!clip.name.StartsWith("__preview"))n++;
   if(n<8)throw new System.Exception(name+" expected eight creature clips, got "+n);
   Debug.Log("CREATURE_ASSET "+name+" clips "+n+" PBR4K");
  }
  AssetDatabase.SaveAssets();
 }
 /// <summary>The Briarhound companion (studio model from the concept art): albedo-only material for the creature path of
 /// CharacterFactory. Skipped when the model is not in this project.</summary>
 public static void PrepareCompanion() {
  foreach(var name in new[]{"Briarhound","Wolf","Kilnwing"})PrepareCompanion(name);     // Claude, 2026-12-09: the SightForge wolf too; 2027-01-01: the fire wyvern
 }
 static void PrepareCompanion(string name) {
  var model=AssetDatabase.LoadAssetAtPath<GameObject>("Assets/Resources/Models/"+name+".fbx");
  var tex=AssetDatabase.LoadAssetAtPath<Texture2D>("Assets/Resources/Monsters/"+name+"_basecolor.png");
  if(!model||!tex)return;
  // Claude, 2027-01-01: an import cut short (Unity stopped while it ran) leaves a model without its bones in the project's
  // cache, and the game then starts without the companion: such a model is imported again.
  bool Broken(GameObject m){foreach(var s in m.GetComponentsInChildren<SkinnedMeshRenderer>(true)){if(!s.sharedMesh||s.bones.Length==0)return true;foreach(var b in s.bones)if(!b)return true;}
   foreach(var c in AssetDatabase.LoadAllAssetsAtPath("Assets/Resources/Models/"+name+".fbx"))if(c is AnimationClip k&&!k.name.StartsWith("__preview")&&(!k.legacy||k.name==""))return true;return m.GetComponentsInChildren<SkinnedMeshRenderer>(true).Length==0;}
  if(Broken(model)){Debug.LogWarning("COMPANION_ASSET "+name+" was imported incomplete: importing it again");AssetDatabase.ImportAsset("Assets/Resources/Models/"+name+".fbx",ImportAssetOptions.ForceUpdate|ImportAssetOptions.ForceSynchronousImport);
   model=AssetDatabase.LoadAssetAtPath<GameObject>("Assets/Resources/Models/"+name+".fbx");if(Broken(model))throw new System.Exception(name+".fbx imports without its bones or clips");}
  string path="Assets/Resources/Monsters/"+name+".mat";
  var material=AssetDatabase.LoadAssetAtPath<Material>(path);
  if(!material){material=new Material(Shader.Find("Standard"));material.name=name;AssetDatabase.CreateAsset(material,path);}
  material.color=Color.white;material.mainTexture=tex;material.SetFloat("_Glossiness",.18f);material.SetFloat("_Metallic",0);
  var normal=AssetDatabase.LoadAssetAtPath<Texture2D>("Assets/Resources/Monsters/"+name+"_normal.png");
  if(normal){material.SetTexture("_BumpMap",normal);material.EnableKeyword("_NORMALMAP");material.SetFloat("_BumpScale",.8f);}
  EditorUtility.SetDirty(material);AssetDatabase.SaveAssets();
  int n=0;foreach(var c in AssetDatabase.LoadAllAssetsAtPath("Assets/Resources/Models/"+name+".fbx"))if(c is AnimationClip clip&&!clip.name.StartsWith("__preview"))n++;
  Debug.Log("COMPANION_ASSET "+name+" clips "+n);
 }
 public static void Build(){Prepare();FHBuild.Build();}
}