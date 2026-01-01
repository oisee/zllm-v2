# ZLLM-V2 vs ZLLM Comparison Report

**Date:** 2026-01-01
**Report ID:** 001
**Author:** Automated Analysis

---

## Executive Summary

This report provides a comprehensive comparison between `zllm-v2` (current repository) and `zllm` (original repository at `../zllm`). The v2 version represents a significant reorganization and expansion of the original ZLLM framework, with approximately **88% more ABAP code** and **55% more source files**.

| Metric | zllm (original) | zllm-v2 |
|--------|-----------------|---------|
| ABAP files | 150 | 232 |
| Lines of ABAP code | ~26,002 | ~48,842 |
| Package structure | 2 packages | 6+ packages |
| Model support | OpenAI-focused | Multi-model (Claude, GPT-4, Mistral, Qwen) |

---

## 1. Project Overview

### 1.1 Original ZLLM

ZLLM is described as a "LangChain-lite for ABAP" - a framework that brings LLM orchestration capabilities to SAP/ABAP systems. Core features include:

- Chain composition for complex workflows
- Prompt templates with dynamic generation
- Memory & state management between steps
- Lazy execution for non-blocking async operations
- Built-in caching, load balancing, and error handling

### 1.2 ZLLM-V2

The v2 version maintains the core framework while adding:

- Multi-model support architecture
- Code analysis and generation tools (YAAC)
- Graph-based data structures
- Enhanced modularity with additional packages

---

## 2. Structural Changes

### 2.1 Package Reorganization

| Original (zllm) | V2 (zllm-v2) | Description |
|-----------------|--------------|-------------|
| `src/zllm_00/` | `src/00/` | Core LLM framework |
| `src/zllm_99/` | `src/99/` | Logging and utilities |
| - | `src/01/` | SDK lite, YAML, text formatting |
| - | `src/02/` | Code generation, YAAC, graph structures |
| - | `src/03/` | SPL, TED handlers, documentation |
| - | `src/04/` | Test infrastructure |
| - | `src/00/00_bin/` | Alternative flow/llm/step interfaces |

### 2.2 abapgit Configuration Changes

```diff
- <NAME>$ZLLM</NAME>
+ (no package name specified)

- <FOLDER_LOGIC>FULL</FOLDER_LOGIC>
+ <FOLDER_LOGIC>MIXED</FOLDER_LOGIC>
```

The folder logic change from `FULL` to `MIXED` allows for more flexible package-to-folder mapping.

---

## 3. Files Removed / Not Migrated

### 3.1 Documentation Files

| File | Description |
|------|-------------|
| `ARCHITECTURE.md` | System architecture documentation |
| `GUIDE.md` | User guide and tutorials |
| `IMPLEMENTATION.md` | Implementation details |
| `LICENSE.md` | License information |

### 3.2 Python Tooling

| File | Description |
|------|-------------|
| `generate_dataset.py` | Dataset generation for token prediction |
| `predict.py` | Token prediction script |
| `train_models.py` | Model training utilities |
| `utils.py` | Python utility functions |
| `requirements.txt` | Python dependencies |

### 3.3 Supporting Files

| File/Directory | Description |
|----------------|-------------|
| `_predictoken/` | Pre-trained token prediction models |
| `abaplint.jsonc` | ABAPLint configuration |
| `.gitignore` | Git ignore rules |

### 3.4 ABAP Classes Removed

From the `zllm_99` package:

- `zcl_blog` - Blog-related functionality
- `zcl_minilog` - Minimal logging class
- `zcx_d` - Exception class (dynamic)
- `zcx_n` - Exception class (normal)
- `zcx_s` - Exception class (static)
- `zcx_.msag` - Message class for exceptions

---

## 4. New Components in V2

### 4.1 Multi-Model Support (Package 00)

#### Claude Integration

| File | Purpose |
|------|---------|
| `zcl_llm_00_claude_in.clas.abap` | Claude input message formatting |
| `zcl_llm_00_claude_out.clas.abap` | Claude response parsing |
| `zcl_llm_00_payload_adapter_cl.clas.abap` | Claude API payload adapter |

#### Predictoken Factory Pattern

| File | Purpose |
|------|---------|
| `zcl_llm_00_predictoken_factory.clas.abap` | Factory for model-specific tokenizers |
| `zcl_llm_00_predictoken_base.clas.abap` | Base class for tokenizers |
| `zcl_llm_00_predictoken_claude.clas.abap` | Claude-specific tokenizer |
| `zcl_llm_00_predictoken_gpt4.clas.abap` | GPT-4 specific tokenizer |
| `zcl_llm_00_predictoken_mistral.clas.abap` | Mistral-specific tokenizer |
| `zcl_llm_00_predictoken_qwen.clas.abap` | Qwen-specific tokenizer |
| `zcl_llm_00_predictoken_test.clas.abap` | Test tokenizer implementation |
| `zif_llm_00_predictoken_v2.intf.abap` | V2 predictoken interface |

#### New Interface

| File | Purpose |
|------|---------|
| `zif_col.intf.abap` | Collection interface |

### 4.2 Package 00/00_bin - Alternative Interfaces

| File | Purpose |
|------|---------|
| `zcl_llm_00_flow.clas.abap` | Flow implementation |
| `zcl_llm_00_llm.clas.abap` | LLM implementation |
| `zcl_llm_00_step.clas.abap` | Step implementation |
| `zcl_llm_00_pat_bak.clas.abap` | Pattern backup |
| `zif_llm_00_flow.intf.abap` | Flow interface |
| `zif_llm_00_llm.intf.abap` | LLM interface |
| `zif_llm_00_step.intf.abap` | Step interface |

### 4.3 Package 01 - SDK & Utilities

| File | Purpose |
|------|---------|
| `zcl_llm_00_sdk_lite.clas.abap` | Lightweight SDK implementation |
| `zcl_llm_00_text_format.clas.abap` | Text formatting utilities |
| `zcl_llm_00_yaml.clas.abap` | YAML parser/generator |
| `zllm_01_yaml_test.prog.abap` | YAML test program |

### 4.4 Package 02 - Code Analysis & Generation (YAAC)

#### Core YAAC Components

| File | Purpose |
|------|---------|
| `zcl_llm_00_yaac.clas.abap` | Yet Another ABAP Compiler - main class |
| `zcl_llm_00_yaac_ctx.clas.abap` | YAAC context base |
| `zcl_llm_00_yaac_ctx_clas.clas.abap` | Context for classes |
| `zcl_llm_00_yaac_ctx_docu.clas.abap` | Context for documentation |
| `zcl_llm_00_yaac_ctx_fugr.clas.abap` | Context for function groups |
| `zcl_llm_00_yaac_ctx_prog.clas.abap` | Context for programs |
| `zcl_llm_00_yaac_parser_enh.clas.abap` | Enhanced parser |
| `zif_llm_00_yaac_ae.intf.abap` | YAAC abstract element interface |

#### Code Generation

| File | Purpose |
|------|---------|
| `zcl_llm_00_cg.clas.abap` | Code generator |
| `zcl_llm_00_cgi.clas.abap` | Code generator interface impl |
| `zcl_llm_00_code_unit.clas.abap` | Code unit handling |

#### Graph Structures

| File | Purpose |
|------|---------|
| `zcl_llm_00_graph.clas.abap` | Graph implementation |
| `zcl_llm_00_edge.clas.abap` | Edge class |
| `zcl_llm_00_edge_id.clas.abap` | Edge identifier |
| `zcl_llm_00_graph_to_doc.clas.abap` | Graph to document converter |
| `zcl_llm_00_node_to_doc.clas.abap` | Node to document converter |
| `zcl_xray_edge.clas.abap` | X-ray edge analysis |

#### Source Analysis

| File | Purpose |
|------|---------|
| `zcl_llm_00_src.clas.abap` | Source code handler |
| `zcl_llm_00_git_source.clas.abap` | Git source integration |
| `zcl_llm_00_es.clas.abap` | Entity services |
| `zcl_llm_00_eac_json.clas.abap` | EAC JSON handling |

#### Enhancement Implementation

| File | Purpose |
|------|---------|
| `zoai_01_enh_01.enhc.xml` | Enhancement composite |
| `zoai_01_enh_01.enho.xml` | Enhancement operation |

#### Function Group

| File | Purpose |
|------|---------|
| `zllm_fg.fugr.*` | Function group with `zllm_ekeke` function |

### 4.5 Package 03 - SPL & TED

| File | Purpose |
|------|---------|
| `zcl_llm_spl.clas.abap` | SPL implementation (moved from 00) |
| `zcl_llm_str_to_ted.clas.abap` | String to TED converter (moved from 00) |
| `zcl_llm_03_ted_event_handler.clas.abap` | TED event handler |
| `zllm_00abap_docu_example_frame.prog.abap` | Documentation example frame |
| `zlocal_abap_annotation_json*.prog.abap` | JSON annotation programs |

### 4.6 Package 04 - Test Infrastructure

| File | Purpose |
|------|---------|
| `zcl_llm_00_test.clas.abap` | Test class |
| `zcl_llm_00_test_interface.clas.abap` | Test interface implementation |
| `zcl_llm_00_test_interface_mock.clas.abap` | Mock implementation |
| `zif_llm_00_test_interface.intf.abap` | Test interface |
| `zllm_04.fugr.*` | Function group for testing |
| `zllm_04_xray_*.prog.abap` | X-ray test programs |
| `zllm_04_rod.tabl.xml` | Test table |

### 4.7 New Database Objects (Package 00)

| Object | Type | Purpose |
|--------|------|---------|
| `zllm_00_cclm.tabl.xml` | Table | CCLM data |
| `zllm_00_doc.tabl.xml` | Table | Document storage |
| `zllm_00_edge.tabl.xml` | Table | Graph edges |
| `zllm_00_node.tabl.xml` | Table | Graph nodes |
| `zllm_00_edge_t.ttyp.xml` | Table Type | Edge table type |
| `zllm_00_node_t.ttyp.xml` | Table Type | Node table type |
| `zllm_00v_cclm.view.xml` | View | CCLM view |
| `zllm_00v_cclm_02.view.xml` | View | CCLM view variant |

### 4.8 New Test Programs (Package 00)

| File | Purpose |
|------|---------|
| `zllm_00_test_claude.prog.abap` | Claude integration test |
| `zllm_00_test_gpt.prog.abap` | GPT integration test |
| `zllm_00_test_ollama.prog.abap` | Ollama integration test |

---

## 5. Code Statistics

### 5.1 Lines of Code by Package

| Package | Files | Estimated LOC |
|---------|-------|---------------|
| `src/00/` | ~170 | ~35,000 |
| `src/01/` | ~8 | ~2,000 |
| `src/02/` | ~35 | ~8,000 |
| `src/03/` | ~8 | ~1,500 |
| `src/04/` | ~15 | ~1,500 |
| `src/99/` | ~8 | ~800 |
| **Total** | **232** | **~48,842** |

### 5.2 Growth Analysis

- **Code increase:** +22,840 lines (~88% growth)
- **File increase:** +82 files (~55% growth)
- **Average file size:** Original ~173 LOC/file, V2 ~210 LOC/file

---

## 6. Architectural Changes

### 6.1 Model Abstraction Layer

V2 introduces a factory pattern for model-specific implementations:

```
zif_llm_00_predictoken_v2 (interface)
    ├── zcl_llm_00_predictoken_base (abstract)
    │   ├── zcl_llm_00_predictoken_claude
    │   ├── zcl_llm_00_predictoken_gpt4
    │   ├── zcl_llm_00_predictoken_mistral
    │   └── zcl_llm_00_predictoken_qwen
    └── zcl_llm_00_predictoken_factory (creates instances)
```

### 6.2 Graph-Based Analysis

V2 adds graph structures for code analysis:

```
zcl_llm_00_graph
    ├── zllm_00_node (table)
    ├── zllm_00_edge (table)
    └── zcl_llm_00_graph_to_doc (converter)
```

### 6.3 YAAC Framework

New code analysis/generation framework:

```
zcl_llm_00_yaac
    ├── zcl_llm_00_yaac_ctx (context base)
    │   ├── zcl_llm_00_yaac_ctx_clas (for classes)
    │   ├── zcl_llm_00_yaac_ctx_fugr (for function groups)
    │   ├── zcl_llm_00_yaac_ctx_prog (for programs)
    │   └── zcl_llm_00_yaac_ctx_docu (for documentation)
    └── zcl_llm_00_yaac_parser_enh (enhanced parser)
```

---

## 7. Missing Migration Items

The following items from the original repository may need attention:

### 7.1 High Priority

| Item | Impact | Recommendation |
|------|--------|----------------|
| `.gitignore` | Git hygiene | Create new `.gitignore` |
| `LICENSE.md` | Legal compliance | Add license file |

### 7.2 Medium Priority

| Item | Impact | Recommendation |
|------|--------|----------------|
| `GUIDE.md` | User onboarding | Create updated documentation |
| `ARCHITECTURE.md` | Developer reference | Document new architecture |
| `abaplint.jsonc` | Code quality | Add linting configuration |

### 7.3 Low Priority

| Item | Impact | Recommendation |
|------|--------|----------------|
| Python tooling | Token prediction training | Migrate if needed |
| `_predictoken/` | Pre-trained models | Migrate if needed |

---

## 8. Recommendations

### 8.1 Immediate Actions

1. **Add `.gitignore`** - Prevent accidental commits of build artifacts
2. **Add `LICENSE.md`** - Ensure legal clarity for the project
3. **Update `README.md`** - Currently only contains "# ZLLM-V2"

### 8.2 Documentation Needs

1. Document the new multi-model architecture
2. Create YAAC framework guide
3. Document graph-based analysis capabilities
4. Update API documentation for new packages

### 8.3 Testing Considerations

1. Ensure test coverage for new predictoken implementations
2. Add integration tests for Claude adapter
3. Test YAAC components thoroughly

---

## 9. Conclusion

ZLLM-V2 represents a significant evolution of the original framework:

- **Expanded model support** from primarily OpenAI to multi-model (Claude, GPT-4, Mistral, Qwen)
- **New code analysis tools** via the YAAC framework
- **Better modularity** with separate packages for different concerns
- **Graph-based structures** for advanced code analysis

The trade-off is increased complexity and the removal of documentation/tooling that should be restored for maintainability.

---

*Report generated: 2026-01-01*
*Repository: /home/alice/dev/zllm-v2*
*Comparison target: /home/alice/dev/zllm*
