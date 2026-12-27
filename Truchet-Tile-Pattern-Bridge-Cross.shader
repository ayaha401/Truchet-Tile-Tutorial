Shader "Custom/Truchet-Tile-Pattern-Bridge-Cross"
{
    Properties
    {
        // UVを何回繰り返すか（タイルの分割数）
        _TileCount ("Tile Count", Float) = 4.0
        // 線の太さの半分（マスの幅を1としたときの大きさ）
        _LineWidth ("Line Width", Range(0.0, 0.25)) = 0.1
        // 上を通る線のまわりにあけるスキマの幅
        _GapWidth ("Gap Width", Range(0.0, 0.2)) = 0.05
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
            float _LineWidth;
            float _GapWidth;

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

            // SDFの内側を1、外側を0にし、境界をsmoothstepでなめらかにする
            float fill(float d)
            {
                // アンチエイリアスの幅を決める
                float aa = fwidth(d);
                return 1.0 - smoothstep(-aa, aa, d);
            }

            float4 frag(v2f i): SV_Target
            {
                // 画面の縦横比を求める
                float aspect = _ScreenParams.x / _ScreenParams.y;

                // UVに縦横比を掛ける
                float2 uv = i.uv;
                uv.x *= aspect;

                // fracで小数部分だけを取り出し、0～1の範囲を繰り返すUVにする
                float2 tileUV = frac(uv * _TileCount);

                // 0.5ずらして、マスの中心を原点(0, 0)にする
                tileUV -= 0.5;

                // 縦線の距離
                float under = abs(tileUV.x) - _LineWidth;

                // 横線の距離
                float over = abs(tileUV.y) - _LineWidth;

                // 交差のスキマの距離
                float gap = abs(tileUV.y) - (_LineWidth + _GapWidth);

                float color = 1.0;

                // 縦線で塗りつぶす
                color = lerp(color, 0.0, fill(under));

                // スキマで塗りつぶす
                color = lerp(color, 1.0, fill(gap));

                // 横線で塗りつぶす
                color = lerp(color, 0.0, fill(over));

                // 色を出力する
                float4 col = float4(color.xxx, 1.0);
                return col;
            }
            ENDHLSL

        }
    }
}
