public abstract class Material {
    Vector3 albedo = new Vector3(0.9, 0.9, 0.9);
    Shader shader;

    Material() {}

    abstract Vector4[][] vertexShader(Triangle triangle, Matrix4 M);
    abstract Vector4 fragmentShader(Vector3 position, Vector4[] varing);

    void attachShader(Shader s) {
        shader = s;
    }
}

public class DepthMaterial extends Material {
    DepthMaterial() {
        shader = new Shader(new DepthVertexShader(), new DepthFragmentShader());
    }

    Vector4[][] vertexShader(Triangle triangle, Matrix4 M) {
        Matrix4 MVP = main_camera.Matrix().mult(M);
        Vector3[] position = triangle.verts;
        Vector4[][] r = shader.vertex.main(new Object[] { position }, new Object[] { MVP });
        return r;
    }

    Vector4 fragmentShader(Vector3 position, Vector4[] varing) {
        return shader.fragment.main(new Object[] { position });
    }
}

public class PhongMaterial extends Material {
    float Kd = 0.5;
    float Ks = 0.5;
    float m = 20;

    PhongMaterial() {
        shader = new Shader(new PhongVertexShader(), new PhongFragmentShader());
    }

    Vector4[][] vertexShader(Triangle triangle, Matrix4 M) {
        Matrix4 MVP = main_camera.Matrix().mult(M);
        Vector3[] position = triangle.verts;
        Vector3[] normal = triangle.normal;
        return shader.vertex.main(new Object[] { position, normal }, new Object[] { MVP, M });
    }

    Vector4 fragmentShader(Vector3 position, Vector4[] varing) {
        // varing[0] 是 w_position, varing[1] 是 w_normal
        return shader.fragment.main(new Object[] { 
            position, 
            varing[0].xyz(), 
            varing[1].xyz(), 
            albedo, 
            new Vector3(Kd, Ks, m) 
        });
    }
}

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
public enum MaterialEnum {
    DM, FM, GM, PM;
}