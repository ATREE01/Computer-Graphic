public class PhongVertexShader extends VertexShader {
    Vector4[][] main(Object[] attribute, Object[] uniform) {
        Vector3[] aVertexPosition = (Vector3[]) attribute[0];
        Vector3[] aVertexNormal = (Vector3[]) attribute[1];
        Matrix4 MVP = (Matrix4) uniform[0];
        Matrix4 M = (Matrix4) uniform[1];
        
        Vector4[] gl_Position = new Vector4[3];
        Vector4[] w_position = new Vector4[3];
        Vector4[] w_normal = new Vector4[3];

        for (int i = 0; i < 3; i++) {
            gl_Position[i] = MVP.mult(aVertexPosition[i].getVector4(1.0));
            w_position[i] = M.mult(aVertexPosition[i].getVector4(1.0));
            w_normal[i] = M.mult(aVertexNormal[i].getVector4(0.0));
        }
        return new Vector4[][] { gl_Position, w_position, w_normal };
    }
}

public class PhongFragmentShader extends FragmentShader {
    Vector4 main(Object[] varying) {
        Vector3 position   = (Vector3) varying[0];
        Vector3 w_position = (Vector3) varying[1];
        Vector3 w_normal   = ((Vector3) varying[2]).unit_vector();
        Vector3 albedo_vec = (Vector3) varying[3];
        Vector3 kdksm      = (Vector3) varying[4];

        Vector3 L = (basic_light.transform.position.sub(w_position)).unit_vector();
        Vector3 V = (main_camera.transform.position.sub(w_position)).unit_vector();
        
        Vector3 ambient = AMBIENT_LIGHT.product(basic_light.light_color);
        Vector3 diffuse = basic_light.light_color.mult(kdksm.x * Math.max(Vector3.dot(w_normal, L), 0.0));
        
        Vector3 R = w_normal.mult(2.0f * Vector3.dot(w_normal, L)).sub(L).unit_vector();
        float specFactor = (float) Math.pow(Math.max(Vector3.dot(V, R), 0.0), kdksm.z);
        Vector3 specular = basic_light.light_color.mult(kdksm.y * specFactor);

        Vector3 final_rgb = albedo_vec.product(ambient.add(diffuse).add(specular));
        return new Vector4(final_rgb.x, final_rgb.y, final_rgb.z, 1.0f);
    }
}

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
        int norm = -50;
        Vector3 c = (Vector3) varying[1];
        
        // 直接輸出，因為光照已經在 Vertex Shader 算好了
        return new Vector4(c.mult(norm), 1.0f);
    }
}