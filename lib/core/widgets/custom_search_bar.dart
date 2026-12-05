import 'package:flutter/material.dart';

class CustomSearchBar extends StatefulWidget {
  final String hintText;
  final bool disable;
  final List<Widget>? trailing;
  final String text;
  final double? elevation;
  final void Function(String)? onChanged;

  const CustomSearchBar({
    super.key,
    required this.hintText,
    this.text = '',
    this.disable = false,
    this.elevation,
    this.trailing,
    this.onChanged,
  });

  @override
  State<CustomSearchBar> createState() => _CustomSearchBarState();
}

class _CustomSearchBarState extends State<CustomSearchBar> {
  final _controller = TextEditingController();
  List<Widget>? _trailing;
  bool _clearButtonShown = false;

  Widget _clearButtonWidget() {
    return IconButton(
      onPressed: () {
        _controller.clear();
        widget.onChanged?.call('');
      },
      icon: const Icon(Icons.clear),
    );
  }

  void _handleOnUpdate() {
    if (_controller.text.isNotEmpty != _clearButtonShown) {
      if (_controller.text.isNotEmpty) {
        setState(
          () => _trailing =
              <Widget>[
                _clearButtonWidget(),
              ] +
              (_trailing ?? []),
        );

        _clearButtonShown = true;
      } else {
        setState(() => _trailing = widget.trailing);
        _clearButtonShown = false;
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _trailing = widget.trailing;
    _controller.addListener(_handleOnUpdate);
  }

  @override
  void dispose() {
    _controller.removeListener(_handleOnUpdate);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant CustomSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.text != widget.text && _controller.text != widget.text) {
      _controller.value = TextEditingValue(
        text: widget.text,
        selection: TextSelection.collapsed(offset: widget.text.length),
      );
    }

    if (oldWidget.trailing != widget.trailing) {
      _trailing =
          (_clearButtonShown ? <Widget>[_clearButtonWidget()] : <Widget>[]) +
          (widget.trailing ?? []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface.withAlpha(160);

    return SearchBar(
      leading: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 10),
        child: Icon(Icons.search),
      ),
      controller: _controller,
      enabled: !widget.disable,
      trailing: _trailing,
      hintText: widget.hintText,
      onChanged: widget.onChanged,
      elevation: WidgetStatePropertyAll(widget.elevation),
      hintStyle: WidgetStateProperty.all(
        TextStyle(color: color),
      ),
    );
  }
}
