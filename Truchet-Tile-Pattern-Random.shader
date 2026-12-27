Shader "Custom/Truchet-Tile-Pattern-Random"
{
    Properties
    {
        // UVを何回繰り返すか（タイルの分割数）
        _TileCount ("Tile Count", Float) = 4.0
        // 円の半径（マスの幅を1としたときの大きさ）
        _Radius ("Radius", Range(0.0, 0.5)) = 0.5
        // 線の太さの半分（マスの幅を1としたときの大きさ）
        _LineWidth ("Line Width", Range(0.0, 0.25)) = 0.1
        // 線の色
        _LineColor ("Line Color", Color) = (0.16, 0.22, 0.38, 1.0)
        // 背景の色
        _BackgroundColor ("Background Color", Color) = (0.95, 0.93, 0.88, 1.0)
    }
    SubShader
    {
        Tags { "RenderType" = "Opaque" }

        Pass
        {
            Cull Off
            HLSLPROGRAM

            #pragma vertex vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            struct appdata
            {
                float4 vertex: POSITION;
                float2 uv: TEXCOORD0;
            };

            struct v2f
            {
                float2 uv: TEXCOORD0;
                float4 vertex: SV_POSITION;
            };

            float _TileCount;
            float _Radius;
            float _LineWidth;
            float4 _LineColor;
            float4 _BackgroundColor;

            v2f vert(appdata v)
            {
                v2f o;
                o.vertex = float4(v.vertex.xy * 2.0, 0.5, 1.0);
                o.uv = v.uv;

                // どの環境でも(0, 0)が左下、Yは上向きに揃える
                #if UNITY_UV_STARTS_AT_TOP
                    o.uv.y = 1 - o.uv.y;
                #endif

                return o;
            }

            // 円のSDF
            float calcCircleSDF(float2 pos, float radius)
            {
                return length(pos) - radius;
            }

            // 回転させる
            float2 rotate(float2 pos, float angle)
            {
                float c = cos(angle);
                float s = sin(angle);
                return float2(pos.x * c - pos.y * s, pos.x * s + pos.y * c);
            }

            // マスの番号から0～1の乱数を作る
            float random(float2 pos)
            {
                return frac(sin(dot(pos, float2(12.9898, 78.233))) * 43758.5453);
            }

            float map(float2 uv)
            {
                // fracで小数部分だけを取り出し、0～1の範囲を繰り返すUVにする
                float2 tileUV = frac(uv * _TileCount);

                // 0.5ずらして、マスの中心を原点(0, 0)にする
                tileUV -= 0.5;

                // floorで整数部分だけを取り出し、マスの番号にする
                float2 cellID = floor(uv * _TileCount);

                // マスの番号から、0°・90°・180°・270°のどれかをランダムに選ぶ
                float angle = floor(random(cellID) * 4.0) * (PI * 0.5);

                // 回転させる
                tileUV = rotate(tileUV, angle);

                // 左上のカドを中心にした円までの距離を求める
                float d1 = calcCircleSDF(tileUV - float2(-0.5, 0.5), _Radius);

                // 右下のカドを中心にした円までの距離を求める
                float d2 = calcCircleSDF(tileUV - float2(0.5, -0.5), _Radius);

                // absで円周からの距離にし、線の太さを引いて線にする
                d1 = abs(d1) - _LineWidth;
                d2 = abs(d2) - _LineWidth;

                // 近いほうの円までの距離を使う
                return min(d1, d2);
            }

            float4 frag(v2f i): SV_Target
            {
                // 画面の縦横比を求める
                float aspect = _ScreenParams.x / _ScreenParams.y;

                // UVに縦横比を掛ける
                float2 uv = i.uv;
                uv.x *= aspect;

                // 模様までの距離を求める
                float d = map(uv);

                // アンチエイリアスの幅を決める
                float aa = fwidth(d);

                // 円の内側を白、外側を黒にし、境界をsmoothstepでなめらかにする
                float circle = 1.0 - smoothstep(-aa, aa, d);

                // 白黒を反転し、線を黒、背景を白にする
                circle = 1.0 - circle;

                // 線と背景に色を付ける
                float3 color = lerp(_LineColor.rgb, _BackgroundColor.rgb, circle);

                // 色を出力する
                float4 col = float4(color, 1.0);
                return col;
            }
            ENDHLSL

        }
    }
}
