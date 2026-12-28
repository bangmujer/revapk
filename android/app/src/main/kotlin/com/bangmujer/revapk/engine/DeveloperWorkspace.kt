package com.bangmujer.revapk.engine

import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.os.Build
import com.android.apksig.ApkSigner
import com.android.apksig.ApkVerifier
import org.json.JSONObject
import java.io.File
import java.security.KeyStore
import java.security.PrivateKey
import java.security.cert.X509Certificate
import java.util.UUID

/** Private per-app project workspace. No auto-install or modification of source APK. */
class DeveloperWorkspace(private val context:Context) {
    private val root=File(context.filesDir,"revapk/developer-workspaces").canonicalFile
    private val idPattern=Regex("^[0-9a-f-]{36}$")
    private val hashPattern=Regex("^[0-9a-f]{64}$")
    private fun project(id:String):File {
        require(idPattern.matches(id))
        val dir=File(root,id).canonicalFile
        require(dir.parentFile==root.canonicalFile && dir.isDirectory)
        return dir
    }
    @Suppress("DEPRECATION")
    private fun debugApk(apk:File) {
        val info=if(Build.VERSION.SDK_INT>=33) context.packageManager.getPackageArchiveInfo(
            apk.path,PackageManager.PackageInfoFlags.of(0)) else context.packageManager.getPackageArchiveInfo(apk.path,0)
        val flags=info?.applicationInfo?.flags
        require(flags!=null && flags and ApplicationInfo.FLAG_DEBUGGABLE!=0) {
            "Select a developer-owned debuggable APK"
        }
    }
    private fun selectSource(root:File,relative:String):File {
        require(relative.length in 1..500 && !relative.startsWith("/") && !relative.contains('\\') &&
            relative.split('/').none { it==".." || it=="." } && relative.endsWith(".smali"))
        val file=File(root,relative).canonicalFile
        require(file.isFile && file.path.startsWith(root.canonicalPath+File.separator) &&
            file.length()<=256*1024)
        return file
    }
    @Synchronized
    fun prepare(path:String,expected:String,dex:String):Map<String,Any> {
        require(hashPattern.matches(expected) && DexRoundtrip.dexName.matches(dex))
        val source=File(path)
        require(source.isFile && source.length() in 1..DexRoundtrip.MAX_APK)
        debugApk(source)
        require(root.mkdirs() || root.isDirectory)
        require((root.listFiles()?.size?:0)<8) { "Maximum 8 mobile workspaces; remove an old workspace first" }
        val id=UUID.randomUUID().toString()
        val dir=File(root,id)
        require(dir.mkdir())
        try{
            val backup=File(dir,"original.apk")
            source.inputStream().use { input ->backup.outputStream().use { output ->
                val buffer=ByteArray(8192);var size=0L
                while(true){val n=input.read(buffer);if(n<0)break;size+=n
                    require(size<=DexRoundtrip.MAX_APK);output.write(buffer,0,n)}
            }}
            require(ManifestParser.sha256Of(backup)==expected) { "APK changed; analyze again" }
            debugApk(backup)
            val raw=File(dir,"original.dex")
            DexRoundtrip.extractDex(backup,dex,raw)
            val sources=File(dir,"smali")
            val api=DexRoundtrip.disassemble(raw,sources)
            val metadata=JSONObject().put("sha256",expected).put("dex",dex).put("api",api)
            File(dir,"project.json").writeText(metadata.toString())
            return mapOf("id" to id,"dex" to dex,"api" to api,
                "files" to DexRoundtrip.sourceFiles(sources).map { it.relativeTo(sources).invariantSeparatorsPath })
        }catch(e:Exception){dir.deleteRecursively();throw e}
    }
    @Synchronized
    fun list():List<Map<String,String>> = (root.listFiles()?:emptyArray()).filter { it.isDirectory && idPattern.matches(it.name) }
        .map { dir ->
            val meta=try{JSONObject(File(dir,"project.json").readText())}catch(e:Exception){JSONObject()}
            mapOf("id" to dir.name,"sha256" to meta.optString("sha256"),"dex" to meta.optString("dex"))
        }

    @Synchronized
    fun resume(id:String,hash:String):Map<String,Any>{
        val dir=project(id)
        val meta=JSONObject(File(dir,"project.json").readText())
        require(meta.getString("sha256")==hash && ManifestParser.sha256Of(File(dir,"original.apk"))==hash)
        val sources=File(dir,"smali")
        return mapOf("id" to id,"dex" to meta.getString("dex"),"api" to meta.getInt("api"),
            "files" to DexRoundtrip.sourceFiles(sources).map {it.relativeTo(sources).invariantSeparatorsPath})
    }

    @Synchronized
    fun read(id:String,relative:String):Map<String,String> {
        val file=selectSource(File(project(id),"smali"),relative)
        return mapOf("text" to file.readText(Charsets.UTF_8),"sha256" to ManifestParser.sha256Of(file))
    }
    @Synchronized
    fun rebuild(id:String,relative:String,expected:String,replacement:String):Map<String,Any> {
        val dir=project(id)
        val metadata=JSONObject(File(dir,"project.json").readText())
        val base=File(dir,"original.apk")
        require(ManifestParser.sha256Of(base)==metadata.getString("sha256")) { "Original backup mismatch" }
        debugApk(base)
        val sources=File(dir,"smali")
        val selected=selectSource(sources,relative)
        val bytes=replacement.toByteArray(Charsets.UTF_8)
        require(hashPattern.matches(expected) && ManifestParser.sha256Of(selected)==expected &&
            bytes.size in 1..256*1024 && !replacement.contains('\u0000')) { "Invalid or outdated source edit" }
        val results=File(dir,"variants")
        require(results.mkdirs()||results.isDirectory)
        require((results.listFiles()?.size?:0)<4) { "Maximum 4 variants per workspace" }
        val variantId=UUID.randomUUID().toString()
        val variant=File(results,variantId)
        require(variant.mkdir())
        try{
            val edited=File(variant,"smali")
            require(sources.copyRecursively(edited,overwrite=false))
            selectSource(edited,relative).writeBytes(bytes)
            val dex=File(variant,"rebuilt.dex")
            DexRoundtrip.assemble(edited,dex,metadata.getInt("api"),File(dir,"original.dex"))
            val out=File(variant,"unsigned.apk")
            DexRoundtrip.replaceDex(base,metadata.getString("dex"),dex,out)
            File(variant,"variant.json").writeText(JSONObject().put("source",relative)
                .put("originalSourceSha256",expected).put("editedSourceSha256",ManifestParser.sha256Of(selectSource(edited,relative)))
                .put("unsignedSha256",ManifestParser.sha256Of(out)).toString())
            // Keep new DEX and original/edited hashes; working Smali need not persist twice.
            edited.deleteRecursively()
            return mapOf("variant" to variantId,"apk" to out.path,"dex" to dex.path,
                "sha256" to ManifestParser.sha256Of(out),"signed" to false)
        }catch(e:Exception){variant.deleteRecursively();throw e}
    }
    /** Explicit own PKCS#12 key. Re-align and verify a fresh output. No key copied/stored. */
    @Synchronized
    fun sign(id:String,variantId:String,keyPath:String,alias:String,password:String):Map<String,Any> {
        require(idPattern.matches(variantId) && alias.length in 1..128 && password.length<=256)
        val dir=File(project(id),"variants/$variantId").canonicalFile
        require(dir.parentFile==File(project(id),"variants").canonicalFile && dir.isDirectory)
        val input=File(dir,"unsigned.apk")
        val meta=JSONObject(File(dir,"variant.json").readText())
        require(ManifestParser.sha256Of(input)==meta.getString("unsignedSha256"))
        val keyFile=File(keyPath)
        require(keyFile.isFile && keyFile.length() in 1..1024*1024)
        val secret=password.toCharArray()
        val output=File(dir,"signed.apk")
        require(!output.exists())
        try{
            val store=KeyStore.getInstance("PKCS12")
            keyFile.inputStream().use {store.load(it,secret)}
            val key=store.getKey(alias,secret) as? PrivateKey ?: error("Alias is not a private key")
            val chain=store.getCertificateChain(alias)?.map {it as X509Certificate} ?: error("Certificate chain missing")
            val signer=ApkSigner.SignerConfig.Builder(alias,key,chain).build()
            ApkSigner.Builder(listOf(signer)).setInputApk(input).setOutputApk(output)
                .setV1SigningEnabled(true).setV2SigningEnabled(true).setV3SigningEnabled(true)
                .setV4SigningEnabled(false).setAlignmentPreserved(false)
                .setLibraryPageAlignmentBytes(16384).build().sign()
            val verified=ApkVerifier.Builder(output).build().verify()
            require(verified.isVerified) { "Signature verification failed" }
            return mapOf("apk" to output.path,"sha256" to ManifestParser.sha256Of(output),"signed" to true,
                "v1" to verified.isVerifiedUsingV1Scheme,"v2" to verified.isVerifiedUsingV2Scheme,
                "v3" to verified.isVerifiedUsingV3Scheme)
        }catch(e:Exception){output.delete();throw e}
        finally{secret.fill('\u0000')}
    }
    @Synchronized
    fun remove(id:String):Boolean=project(id).deleteRecursively()
}
