"""Exercise AMCT GPU calibration/export; synthetic data is not an accuracy test."""

import argparse
import json
from pathlib import Path
import sys

import onnx
import torch
from torch import nn
import hotwheels.amct_pytorch as amct


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=False)
    assert torch.cuda.is_available(), "GPU is required; CPU fallback is not allowed"
    assert Path(sys.prefix).name == "haisi-quant", sys.prefix
    torch.manual_seed(42)
    model = nn.Sequential(
        nn.Conv2d(3, 8, 3, padding=1),
        nn.BatchNorm2d(8),
        nn.ReLU(),
        nn.Conv2d(8, 4, 1),
        nn.ReLU(),
    ).eval().cuda()
    sample = torch.randn(1, 3, 32, 32, device="cuda")
    config = str(args.output / "config.json")
    amct.create_quant_config_fx(config, model)
    quantized = amct.create_quant_model_fx(config, model)
    amct.enable_quantization(quantized, calibration=True)
    with torch.no_grad():
        for _ in range(2):
            quantized(torch.randn_like(sample))
        amct.enable_quantization(quantized, fake_quant=True)
        result = quantized(sample)
        assert result.is_cuda and torch.isfinite(result).all()
        amct.save_quant_model_fx(quantized, str(args.output / "smoke"), sample)
    torch.cuda.synchronize()
    exports = sorted(args.output.glob("*.onnx"))
    assert exports, "AMCT did not export any ONNX files"
    graphs = {}
    for export in exports:
        graph = onnx.load(str(export))
        assert graph.graph.node, f"Empty graph: {export}"
        graphs[export.name] = sorted({node.op_type for node in graph.graph.node})
    report = {
        "python": sys.version,
        "prefix": sys.prefix,
        "torch": torch.__version__,
        "torch_cuda": torch.version.cuda,
        "amct": amct.__version__,
        "gpu": torch.cuda.get_device_name(0),
        "output_shape": list(result.shape),
        "onnx_graphs": graphs,
        "scope": "Synthetic GPU calibration/export only; no model accuracy claim",
    }
    (args.output / "report.json").write_text(json.dumps(report, indent=2) + "\n")
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
