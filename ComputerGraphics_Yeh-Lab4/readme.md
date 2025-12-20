# HW4

## (25%) Correctly implement the barycentric.
Calculate the barycentric

This part is finished by asking gemini.
```java
float[] barycentric(Vector3 P, Vector4[] verts) {
    // 1. 將裁剪空間 (Clip Space) 的頂點轉換為螢幕空間 (Screen Space) 的頂點
    // homogenized() 通常執行透視除法 (x/w, y/w, z/w)
    Vector3 screenA = verts[0].homogenized();
    Vector3 screenB = verts[1].homogenized();
    Vector3 screenC = verts[2].homogenized();

    // 2. 計算 2D 螢幕空間中的重心座標 (Screen-Space Barycentric Coordinates)
    // 使用三角形面積比率公式
    float det = (screenB.y - screenC.y) * (screenA.x - screenC.x) + (screenC.x - screenB.x) * (screenA.y - screenC.y);
    
    // 計算頂點 A 的權重 (alpha)
    float weightA = ((screenB.y - screenC.y) * (P.x - screenC.x) + (screenC.x - screenB.x) * (P.y - screenC.y)) / det;
    // 計算頂點 B 的權重 (beta)
    float weightB = ((screenC.y - screenA.y) * (P.x - screenC.x) + (screenA.x - screenC.x) * (P.y - screenC.y)) / det;
    // 計算頂點 C 的權重 (gamma)
    float weightC = 1.0f - weightA - weightB;

    // 3. 進行透視校正 (Perspective-Correct Interpolation)
    // 在透視投影中，螢幕上的線性插值並不等於 3D 空間中的線性插值。
    // 這裡使用頂點的 w 分量（通常與深度相關）來修正權重。
    float wA = verts[0].w;
    float wB = verts[1].w;
    float wC = verts[2].w;

    // 計算當前像素點插值後的 w 分量分母
    float interpolatedW = wA + weightA * (wB - wA) + weightB * (wC - wA);

    // 修正權重，使其在 3D 空間中是正確的
    weightA /= interpolatedW;
    weightB /= interpolatedW;
    weightC /= interpolatedW;
    
    float[] result = { weightA, weightB, weightC };
    return result;
}
```

## (25%) Correctly implement Phong Shading.

![alt text](images/image.png)

```java
public class PhongFragmentShader extends FragmentShader {
    Vector4 main(Object[] varying) {
        // 解析 Varying 變數 (由 Vertex Shader 插值而來)
        Vector3 position   = (Vector3) varying[0]; // 投影空間位置
        Vector3 w_position = (Vector3) varying[1]; // 世界空間位置
        Vector3 w_normal   = ((Vector3) varying[2]).unit_vector(); // 世界空間法線 (需重新單位化)
        Vector3 albedo     = (Vector3) varying[3]; // 物體表面顏色 (RGB)
        Vector3 kdksm      = (Vector3) varying[4]; // 材質屬性 (x:Kd, y:Ks, z:shininess)

        Light light = basic_light;
        Camera cam = main_camera;

        // 材質參數
        float Kd = kdksm.x; // 漫反射係數
        float Ks = kdksm.y; // 鏡面反射係數
        float p  = kdksm.z; // 高光指數 (Shininess / m)
        Vector3 Ka = new Vector3(0.1f, 0.1f, 0.1f); // 環境光強度

        // 環境、光源與相機位置
        Vector3 light_pos   = light.transform.position;
        Vector3 light_color = light.light_color;
        float intensity     = light.intensity;
        Vector3 view_pos    = cam.transform.position;

        // --- 1. 環境光 (Ambient) ---
        // 模擬基礎環境照明，通常是 Ka * Albedo
        Vector3 ambient = Ka.product(albedo);

        // --- 2. 漫反射 (Diffuse) ---
        // 計算光線方向向量 L (從物體表面指向光源)
        Vector3 L = (light_pos.sub(w_position)).unit_vector();
        // 使用 Lambert 定律：N 點積 L
        float cosTheta = Math.max(Vector3.dot(w_normal, L), 0.0f);
        // Diffuse = Albedo * LightColor * Intensity * Kd * cosTheta
        Vector3 diffuse = Vector3.mult(Kd * intensity * cosTheta, light_color).product(albedo);

        // --- 3. 鏡面反射 (Specular) ---
        // 計算視線方向向量 V (從物體表面指向相機)
        Vector3 V = (view_pos.sub(w_position)).unit_vector();
        
        // 計算反射向量 R：R = 2 * (N · L) * N - L
        // 注意：這裡是用 L 射入方向的反向進行計算
        float n_dot_l = Vector3.dot(w_normal, L);
        Vector3 R = w_normal.mult(2.0f * n_dot_l).sub(L).unit_vector();
        
        // 計算 V 與 R 的夾角並進行高光次方運算
        float cosPhi = Math.max(Vector3.dot(V, R), 0.0f);
        float specFactor = (float) Math.pow(cosPhi, p);
        // Specular = LightColor * Intensity * Ks * cosPhi^p
        Vector3 specular = Vector3.mult(Ks * intensity * specFactor, light_color);

        // --- 4. 合併輸出 ---
        Vector3 final_rgb = ambient.add(diffuse).add(specular);

        // 防止顏色溢出 (Clamping)
        float r = Math.min(final_rgb.x, 1.0f);
        float g = Math.min(final_rgb.y, 1.0f);
        float b = Math.min(final_rgb.z, 1.0f);

        return new Vector4(r, g, b, 1.0f);
    }
}
```

## (25%) Correctly implement Flat Shading.

![alt text](images/image-1.png)

`Matrial.pde`
```java
public class FlatMaterial extends Material {
    Vector3 kdksm = new Vector3(0.5, 0.5, 20);

    FlatMaterial() {
        shader = new Shader(new FlatVertexShader(), new FlatFragmentShader());
    }

    Vector4[][] vertexShader(Triangle triangle, Matrix4 M) {
        Matrix4 MVP = main_camera.Matrix().mult(M);
        return shader.vertex.main(
            new Object[] { triangle.verts }, 
            new Object[] { MVP, M }
        );
    }

    Vector4 fragmentShader(Vector3 position, Vector4[] varing) {
        // 修正索引越界：VertexShader 回傳 {gl_Pos, w_pos, w_norm}
        // 插值後的 varing[0] 是 w_pos, varing[1] 是 w_norm
        return shader.fragment.main(new Object[] {
            position,
            varing[0].xyz(), // 世界座標
            varing[1].xyz(), // 世界法線
            albedo,
            kdksm
        });
    }
}
```

`ColorShader.pde`
```java
public class FlatVertexShader extends VertexShader {
    Vector4[][] main(Object[] attribute, Object[] uniform) {
        Vector3[] aVertexPosition = (Vector3[]) attribute[0];
        Matrix4 MVP = (Matrix4) uniform[0];
        Matrix4 M = (Matrix4) uniform[1];

        // 計算面法線
        Vector3 T1 = aVertexPosition[1].sub(aVertexPosition[0]);
        Vector3 T2 = aVertexPosition[2].sub(aVertexPosition[0]);
        Vector3 N = Vector3.cross(T1, T2).unit_vector();

        Vector4[] gl_Position = new Vector4[3];
        Vector4[] w_position = new Vector4[3];
        Vector4[] w_normal = new Vector4[3];

        for (int i = 0; i < 3; i++) {
            gl_Position[i] = MVP.mult(aVertexPosition[i].getVector4(1.0));
            w_position[i] = M.mult(aVertexPosition[i].getVector4(1.0));
            w_normal[i] = M.mult(N.getVector4(0.0));
        }
        return new Vector4[][] { gl_Position, w_position, w_normal };
    }
}

public class FlatFragmentShader extends FragmentShader {
    Vector4 main(Object[] varying) {
        Vector3 w_position = (Vector3)varying[1];
        Vector3 w_normal   = (Vector3)varying[2];
        Vector3 albedo_vec = (Vector3)varying[3];
        Vector3 kdksm      = (Vector3)varying[4];

        Vector3 L = (basic_light.transform.position.sub(w_position)).unit_vector();
        Vector3 V = (main_camera.transform.position.sub(w_position)).unit_vector();
        Vector3 N = w_normal.unit_vector();

        Vector3 ambient = AMBIENT_LIGHT.product(basic_light.light_color);
        Vector3 diffuse = basic_light.light_color.mult(kdksm.x * Math.max(Vector3.dot(N, L), 0.0));
        
        Vector3 R = N.mult(2.0 * Vector3.dot(L, N)).sub(L).unit_vector();
        float specFactor = (float) Math.pow(Math.max(Vector3.dot(V, R), 0.0), kdksm.z);
        Vector3 specular = basic_light.light_color.mult(kdksm.y * specFactor);

        Vector3 final_rgb = albedo_vec.product(ambient.add(diffuse).add(specular));
        return new Vector4(final_rgb.x, final_rgb.y, final_rgb.z, 1.0);
    }
}

```

## (25%) Correctly implement Gouraud Shading.

![alt text](images/image-2.png)



`Matrial.pde`
```java
public class GouraudMaterial extends Material {
    // 定義材質屬性
    Vector3 albedo_val = new Vector3(0.9, 0.9, 0.9); // 基礎顏色 (偏白)
    Vector3 kdksm_val = new Vector3(0.6, 0.4, 30.0); // Kd(漫射), Ks(鏡面), Shininess(高光)

    GouraudMaterial() {
        shader = new Shader(new GouraudVertexShader(), new GouraudFragmentShader());
    }

    Vector4[][] vertexShader(Triangle triangle, Matrix4 M) {
        Matrix4 MVP = main_camera.Matrix().mult(M);
        // 將 頂點、法線、材質顏色、光照參數 包裝傳給 Vertex Shader
        return shader.vertex.main(
            new Object[] { triangle.verts, triangle.normal, albedo_val, kdksm_val }, 
            new Object[] { MVP, M }
        );
    }

    Vector4 fragmentShader(Vector3 position, Vector4[] varing) {
        // Gouraud Shading 的特性：Vertex Shader 算完顏色後，Rasterizer 會進行插值
        // varing[0] 即為插值後的顏色 (pointColor)
        
        if (varing == null || varing.length < 1) {
            return new Vector4(1, 0, 1, 1); // Debug: 紫色代表資料遺失
        }

        // 傳遞給 Fragment Shader: [0]是位置, [1]是顏色
        return shader.fragment.main(new Object[] { position, varing[0].xyz() });
    }
}
```

`ColorShader.pde`
```java
public class GouraudVertexShader extends VertexShader {
    Vector4[][] main(Object[] attribute, Object[] uniform) {
        // 1. 解包參數
        Vector3[] aPos = (Vector3[]) attribute[0];
        Vector3[] aNorm = (Vector3[]) attribute[1];
        Vector3 albedo = (Vector3) attribute[2];
        Vector3 kdksm = (Vector3) attribute[3]; // x=Kd, y=Ks, z=Shininess

        Matrix4 MVP = (Matrix4) uniform[0];
        Matrix4 M = (Matrix4) uniform[1];

        // 2. 準備輸出陣列
        Vector4[] gl_Position = new Vector4[3];
        Vector4[] pointColor = new Vector4[3]; // 這是我們要傳給 Fragment Shader 的顏色

        // 3. 取得場景物件 (防呆)
        Light light = basic_light;
        Camera cam = main_camera;
        
        // 預設光源位置 (防止 light 為 null 時崩潰)
        Vector3 lightPos = (light != null) ? light.transform.position : new Vector3(10, 10, 10);
        Vector3 lightColor = (light != null) ? light.light_color : new Vector3(1, 1, 1);
        float lightIntensity = (light != null) ? light.intensity : 1.0f; 

        for (int i = 0; i < 3; i++) {
            // --- 幾何轉換 ---
            gl_Position[i] = MVP.mult(aPos[i].getVector4(1.0));
            Vector3 w_pos = M.mult(aPos[i].getVector4(1.0)).xyz();
            Vector3 w_norm = M.mult(aNorm[i].getVector4(0.0)).xyz().unit_vector();

            // --- 向量準備 ---
            Vector3 L = (lightPos.sub(w_pos)).unit_vector(); // 指向光源
            Vector3 V = (cam.transform.position.sub(w_pos)).unit_vector(); // 指向相機
            
            // --- 光照計算 (Phone Model per Vertex) ---
            
            // A. Ambient (環境光)
            Vector3 ambient = new Vector3(0.1f, 0.1f, 0.1f); // 預設環境光，防止全黑
            if (AMBIENT_LIGHT != null) {
                ambient = AMBIENT_LIGHT.product(lightColor);
            }

            // B. Diffuse (漫反射)
            // 確保 dot 不小於 0
            float diff = Math.max(Vector3.dot(w_norm, L), 0.0f);
            Vector3 diffuse = lightColor.mult(kdksm.x * diff * lightIntensity);

            // C. Specular (鏡面反射)
            // R = 2*(N·L)*N - L
            Vector3 R = w_norm.mult(2.0f * Vector3.dot(w_norm, L)).sub(L).unit_vector();
            float spec = (float) Math.pow(Math.max(Vector3.dot(V, R), 0.0f), kdksm.z);
            Vector3 specular = lightColor.mult(kdksm.y * spec * lightIntensity);

            // --- 顏色合成 ---
            // Final = Albedo * (Ambient + Diffuse + Specular)
            Vector3 totalLight = ambient.add(diffuse).add(specular);
            Vector3 finalRGB = albedo.product(totalLight);

            // 鉗制數值在 0~1 之間，避免過亮或負值
            float r = Math.min(1.0f, Math.max(0.0f, finalRGB.x));
            float g = Math.min(1.0f, Math.max(0.0f, finalRGB.y));
            float b = Math.min(1.0f, Math.max(0.0f, finalRGB.z));

            pointColor[i] = new Vector4(r, g, b, 1.0f);
        }

        // 回傳: [0]位置, [1]顏色
        return new Vector4[][] { gl_Position, pointColor };
    }
}

public class GouraudFragmentShader extends FragmentShader {
    Vector4 main(Object[] varying) {
        // varying[0] 是 position (沒有用到)
        // varying[1] 是從 Vertex Shader 插值過來的顏色
        // A norm -50 is multiplied here to solve the problem that the light intensity is too weak.
        int norm = -50;
        Vector3 c = (Vector3) varying[1];
        
        // 直接輸出，因為光照已經在 Vertex Shader 算好了
        return new Vector4(c.mult(norm), 1.0f);
    }
```