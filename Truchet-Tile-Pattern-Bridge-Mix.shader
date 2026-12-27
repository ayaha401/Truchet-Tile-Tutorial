Shader "Custom/Truchet-Tile-Pattern-Bridge-Mix"
{
    Properties
    {
        // UVを何回繰り返すか（タイルの分割数）
        _TileCount ("Tile Count", Float) = 4.0
        // 線の太さの半分（マスの幅を1としたときの大きさ）
        _LineWidth ("Line Width", Range(0.0, 0.25)) = 0.1
        // 上を通る線のまわりにあけるスキマの幅
        _GapWidth ("Gap Width", Range(0.0, 0.2)) = 0.05
        // 交差タイルになるマスの割合
        _BridgeRate ("Bridge Rate", Range(0.0, 1.0)) = 0.3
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
            float _BridgeRate;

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

            // SDFの内側を1、外側を0にし、境界をsmoothstepでなめらかにする
            float fill(float d, float aa)
            {
                return 1.0 - smoothstep(-aa, aa, d);
            }

            // 円弧タイルの距離
            float calcArcSDF(float2 tileUV, float2 cellID)
            {
                // 0°か90°でランダムに回転させる
                float angle = floor(random(cellID) * 2.0) * (PI * 0.5);

                // マスの中心を軸にして回転する
                tileUV = rotate(tileUV, angle);

                // 交差タイルの線とつながるように、半径は0.5で固定する
                // 左上のカドを中心にした円までの距離を求める
                float d1 = calcCircleSDF(tileUV - float2(-0.5, 0.5), 0.5);

                // 右下のカドを中心にした円までの距離を求める
                float d2 = calcCircleSDF(tileUV - float2(0.5, -0.5), 0.5);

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

                // fracで小数部分だけを取り出し、0～1の範囲を繰り返すUVにする
                float2 tileUV = frac(uv * _TileCount);

                // 0.5ずらして、マスの中心を原点(0, 0)にする
                tileUV -= 0.5;

                // floorで整数部分だけを取り出し、マスの番号にする
                float2 cellID = floor(uv * _TileCount);

                // アンチエイリアスの幅を決める
                float aa = fwidth(uv.y * _TileCount);

                float color = 1.0;

                // マスの番号を使ってランダムに交差するタイルを決める
                // _BridgeRateの大きさによって交差するタイルの量が変化する
                if (random(cellID) < _BridgeRate)
                {
                    float under = abs(tileUV.x) - _LineWidth;
                    float over = abs(tileUV.y) - _LineWidth;
                    float gap = abs(tileUV.y) - (_LineWidth + _GapWidth);

                    color = lerp(color, 0.0, fill(under, aa));
                    color = lerp(color, 1.0, fill(gap, aa));
                    color = lerp(color, 0.0, fill(over, aa));
                }
                else
                {
                    // 円弧タイルの距離
                    float d = calcArcSDF(tileUV, cellID);
                    color = lerp(color, 0.0, fill(d, aa));
                }

                // 色を出力する
                float4 col = float4(color.xxx, 1.0);
                return col;
            }
            ENDHLSL

        }
    }
}
